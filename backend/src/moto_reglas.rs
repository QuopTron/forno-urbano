//! Reglas de la Fase 5 (cocina y delivery):
//! - Avance del motociclista sobre su pedido: salir, llegar y entregar.
//! - Precio de delivery propio del motociclista (si el dueño lo permite).
//! - Minutos en el horno y permiso de precio en los datos del negocio.

use serde_json::{json, Map, Value};

/// Calcula el nuevo (estado, moto_estado) según la acción del motociclista.
/// Secuencia: confirmado/en_preparacion -> salir -> llegar -> entregar.
pub fn transicion_moto(
    estado: &str,
    moto_estado: &str,
    accion: &str,
) -> Result<(&'static str, &'static str), &'static str> {
    match accion {
        "salir" if estado == "confirmado" || estado == "en_preparacion" => {
            Ok(("en_camino", "salio"))
        }
        "salir" => Err("El pedido todavía no está listo para salir."),
        "llegar" if estado == "en_camino" && moto_estado == "salio" => {
            Ok(("en_camino", "llego"))
        }
        "llegar" => Err("Primero marca que saliste a entregar."),
        "entregar"
            if estado == "en_camino"
                && (moto_estado == "salio" || moto_estado == "llego") =>
        {
            Ok(("entregado", "entrego"))
        }
        "entregar" => Err("Primero marca que saliste a entregar."),
        _ => Err("Acción de motociclista no válida."),
    }
}

/// Valida el precio de delivery que pone el motociclista (0 a 200).
pub fn validar_precio_moto(precio: i64) -> Result<i64, &'static str> {
    if !(0..=200).contains(&precio) {
        return Err("El precio de delivery debe estar entre 0 y 200.");
    }
    Ok(precio)
}

/// Copia al mapa de cambios del negocio las reglas de cocina y del moto:
/// `horno_min` (minutos por pizza en el horno) y `moto_precio_activo`.
pub fn aplicar_reglas_cocina_moto(
    entrada: &Map<String, Value>,
    cambios: &mut Map<String, Value>,
) -> Result<(), &'static str> {
    if let Some(v) = entrada.get("horno_min") {
        let Some(n) = v.as_i64() else {
            return Err("Los minutos en el horno deben ser un número entero.");
        };
        if !(1..=20).contains(&n) {
            return Err("Los minutos en el horno deben estar entre 1 y 20.");
        }
        cambios.insert("horno_min".into(), json!(n));
    }
    if let Some(v) = entrada.get("moto_precio_activo") {
        let Some(b) = v.as_bool() else {
            return Err("El permiso de precio del motociclista debe ser sí o no.");
        };
        cambios.insert("moto_precio_activo".into(), json!(b));
    }
    Ok(())
}
