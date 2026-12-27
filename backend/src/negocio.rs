//! Datos públicos del negocio que configura el dueño.
//! Se guardan como un JSON parcial en la tabla `ajustes` (clave = "negocio")
//! y se mesclan sobre los valores por defecto de `data/menu.json`.

use serde_json::{json, Map, Value};
use wasm_bindgen::JsValue;
use worker::*;

use crate::{error_response, json_ok, menu_value, usuario_actual};

/// Campos de texto que el dueño puede editar y su largo máximo.
const CAMPOS_TEXTO: [(&str, usize); 9] = [
    ("whatsapp", 20),
    ("whatsapp_visible", 20),
    ("direccion", 160),
    ("horario", 120),
    ("correo", 120),
    ("tiktok", 60),
    ("mision", 600),
    ("vision", 600),
    ("historia", 900),
];

/// Junta los valores por defecto con lo guardado por el dueño.
/// Lo guardado pisa solo las claves conocidas; el resto queda por defecto.
pub fn fusionar_negocio(base: &Value, guardado: &Value) -> Value {
    let mut salida = base.clone();
    if let (Some(destino), Some(origen)) = (salida.as_object_mut(), guardado.as_object()) {
        for (clave, valor) in origen {
            if destino.contains_key(clave) {
                destino.insert(clave.clone(), valor.clone());
            }
        }
    }
    salida
}

/// Devuelve el negocio público: menu.json + ajustes guardados por el dueño.
pub async fn leer_negocio(db: &D1Database) -> Result<Value> {
    let base = menu_value()
        .get("negocio")
        .cloned()
        .unwrap_or_else(|| json!({}));
    let guardado: Option<String> = db
        .prepare("SELECT valor FROM ajustes WHERE clave = 'negocio'")
        .first(Some("valor"))
        .await?;
    let guardado_valor: Value = guardado
        .and_then(|t| serde_json::from_str(&t).ok())
        .unwrap_or_else(|| json!({}));
    Ok(fusionar_negocio(&base, &guardado_valor))
}

/// PUT /api/admin/negocio: valida y guarda los datos públicos.
/// Solo el dueño puede cambiar la información del negocio.
pub async fn admin_guardar_negocio(mut req: Request, ctx: RouteContext<()>) -> Result<Response> {
    let usuario = match usuario_actual(&req, &ctx.env).await? {
        Ok(u) => u,
        Err(r) => return Ok(r),
    };
    if usuario.rol != "dueno" {
        return Ok(error_response(
            403,
            "Solo el dueño puede cambiar los datos del negocio.",
        ));
    }
    let body: Value = match req.json().await {
        Ok(v) => v,
        Err(_) => return Ok(error_response(400, "Datos inválidos.")),
    };
    let Some(entrada) = body.as_object() else {
        return Ok(error_response(400, "Datos inválidos."));
    };
    let db = ctx.env.d1("DB")?;

    // 1) Textos permitidos: se recortan y se limitan de largo.
    let mut cambios: Map<String, Value> = Map::new();
    for (clave, maximo) in CAMPOS_TEXTO {
        if let Some(v) = entrada.get(clave).and_then(|x| x.as_str()) {
            let texto: String = v.trim().chars().take(maximo).collect();
            cambios.insert(clave.to_string(), Value::String(texto));
        }
    }
    // 2) Ubicación del local en el mapa (Sucre); se validan los rangos.
    if let (Some(lat), Some(lng)) = (
        entrada.get("mapa_lat").and_then(|x| x.as_f64()),
        entrada.get("mapa_lng").and_then(|x| x.as_f64()),
    ) {
        if (-90.0..=90.0).contains(&lat) && (-180.0..=180.0).contains(&lng) {
            cambios.insert("mapa".into(), json!({ "lat": lat, "lng": lng }));
        }
    }
    // 2b) Reglas del menú: porciones (mínimo 6) y aditamentos activos.
    if let Err(msg) = crate::menu_reglas::aplicar_reglas(entrada, &mut cambios) {
        return Ok(error_response(400, msg));
    }
    // 2c) Precio del delivery: modo (fijo, promedio o por km) y tarifas.
    if let Err(msg) = crate::checkout_reglas::aplicar_reglas_delivery(entrada, &mut cambios) {
        return Ok(error_response(400, msg));
    }
    // 2d) Cocina y moto: minutos en el horno y permiso de precio del moto.
    if let Err(msg) = crate::moto_reglas::aplicar_reglas_cocina_moto(entrada, &mut cambios) {
        return Ok(error_response(400, msg));
    }
    if cambios.is_empty() {
        return Ok(error_response(400, "No hay datos para guardar."));
    }

    // 3) Se conserva lo ya guardado y se reemplazan solo las claves recibidas.
    let previo: Option<String> = db
        .prepare("SELECT valor FROM ajustes WHERE clave = 'negocio'")
        .first(Some("valor"))
        .await?;
    let mut todo: Map<String, Value> = previo
        .and_then(|t| serde_json::from_str::<Value>(&t).ok())
        .and_then(|v| v.as_object().cloned())
        .unwrap_or_default();
    for (clave, valor) in cambios {
        todo.insert(clave, valor);
    }
    db.prepare(
        "INSERT INTO ajustes (clave, valor) VALUES ('negocio', ?) \
         ON CONFLICT(clave) DO UPDATE SET valor = excluded.valor",
    )
    .bind(&[JsValue::from_str(&serde_json::to_string(&Value::Object(todo))?)])?
    .run()
    .await?;

    let negocio = leer_negocio(&db).await?;
    json_ok(&json!({ "negocio": negocio }))
}
