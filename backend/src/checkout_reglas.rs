//! Reglas de la Fase 4 (checkout y pago): precio de envío (fijo, promedio o
//! por km), pago en efectivo (con cuánto paga el cliente) y hora de recojo
//! con anticipación. Las usan `crear_pedido` y el guardado del negocio.

use serde_json::{json, Map, Value};

/// Modos de precio de envío que puede elegir el dueño.
pub const DELIVERY_MODOS: [&str; 3] = ["fijo", "promedio", "por_km"];

/// Reglas de envío vigentes: modo, precio fijo (o base) y tarifa por km.
pub struct ReglasEnvio {
    pub modo: String,
    pub precio: i64,
    pub por_km: i64,
}

impl ReglasEnvio {
    /// Lee las reglas del negocio; sin datos usa precio fijo en 0.
    pub fn desde_negocio(negocio: &Value) -> Self {
        let modo = negocio["delivery_modo"].as_str().unwrap_or("fijo");
        let modo = if DELIVERY_MODOS.contains(&modo) { modo } else { "fijo" };
        Self {
            modo: modo.to_string(),
            precio: negocio["delivery_precio"].as_i64().unwrap_or(0).clamp(0, 200),
            por_km: negocio["delivery_por_km"].as_i64().unwrap_or(0).clamp(0, 100),
        }
    }

    /// Precio de envío según la distancia (km) entre el local y el cliente.
    /// - fijo: el precio fijo para todos.
    /// - por_km: base + tarifa por km (redondeo hacia arriba).
    /// - promedio: punto medio entre el precio fijo y el de por km.
    /// Sin distancia conocida se cobra solo el precio base.
    pub fn precio_para(&self, km: Option<f64>) -> i64 {
        let Some(km) = km else { return self.precio };
        let km = km.clamp(0.0, 60.0);
        let por_km = self.precio + (km * self.por_km as f64).ceil() as i64;
        match self.modo.as_str() {
            "por_km" => por_km,
            "promedio" => (self.precio + por_km + 1) / 2,
            _ => self.precio,
        }
    }
}

/// Distancia aproximada en km entre dos puntos (fórmula de Haversine).
pub fn distancia_km(lat1: f64, lng1: f64, lat2: f64, lng2: f64) -> f64 {
    const RADIO_TIERRA_KM: f64 = 6371.0;
    let (p1, p2) = (lat1.to_radians(), lat2.to_radians());
    let dp = (lat2 - lat1).to_radians();
    let dl = (lng2 - lng1).to_radians();
    let a = (dp / 2.0).sin().powi(2) + p1.cos() * p2.cos() * (dl / 2.0).sin().powi(2);
    2.0 * RADIO_TIERRA_KM * a.sqrt().asin()
}

/// Valida el pago en efectivo: sin monto = paga exacto; con monto, no puede
/// ser menor al total. Devuelve el monto con el que paga (o None = exacto).
pub fn validar_efectivo(paga_con: Option<i64>, total: i64) -> Result<Option<i64>, String> {
    match paga_con {
        None | Some(0) => Ok(None),
        Some(m) if m < 0 => Err("El monto con el que pagas no puede ser negativo.".into()),
        Some(m) if m < total => Err(format!(
            "El monto con el que pagas debe cubrir el total ({total})."
        )),
        Some(m) if m > 100_000 => Err("El monto con el que pagas es demasiado alto.".into()),
        Some(m) => Ok(Some(m)),
    }
}

/// Valida la hora de recojo con anticipación ("HH:MM") o la deja vacía.
pub fn validar_recojo_hora(hora: Option<&str>) -> Result<Option<String>, String> {
    let Some(h) = hora.map(str::trim).filter(|h| !h.is_empty()) else {
        return Ok(None);
    };
    let mut partes = h.split(':');
    let (Some(hh), Some(mm), None) = (partes.next(), partes.next(), partes.next()) else {
        return Err("La hora de recojo debe tener el formato HH:MM.".into());
    };
    let (Ok(hh), Ok(mm)) = (hh.parse::<u32>(), mm.parse::<u32>()) else {
        return Err("La hora de recojo debe tener el formato HH:MM.".into());
    };
    if hh > 23 || mm > 59 {
        return Err("La hora de recojo no es válida.".into());
    }
    Ok(Some(format!("{hh:02}:{mm:02}")))
}

/// Copia al mapa de cambios del negocio las reglas de envío válidas.
pub fn aplicar_reglas_delivery(
    entrada: &Map<String, Value>,
    cambios: &mut Map<String, Value>,
) -> Result<(), &'static str> {
    if let Some(modo) = entrada.get("delivery_modo").and_then(|x| x.as_str()) {
        let modo = modo.trim().to_lowercase();
        if !DELIVERY_MODOS.contains(&modo.as_str()) {
            return Err("Elige un modo de envío: fijo, promedio o por km.");
        }
        cambios.insert("delivery_modo".into(), Value::String(modo));
    }
    for (clave, maximo, msg) in [
        ("delivery_precio", 200, "El precio de envío debe estar entre 0 y 200."),
        ("delivery_por_km", 100, "La tarifa por km debe estar entre 0 y 100."),
    ] {
        let Some(valor) = entrada.get(clave) else { continue };
        let Some(n) = valor.as_i64() else {
            return Err(msg);
        };
        if !(0..=maximo).contains(&n) {
            return Err(msg);
        }
        cambios.insert(clave.into(), json!(n));
    }
    Ok(())
}
