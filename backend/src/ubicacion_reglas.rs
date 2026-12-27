//! Estructuras y reglas de las ubicaciones del cliente (1 a 3 por usuario).
//! Se separan de los manejadores HTTP para mantener archivos cortos.

use serde::{Deserialize, Serialize};
use serde_json::{json, Value};
use wasm_bindgen::JsValue;
use worker::*;

/// Máximo de ubicaciones por cliente y etiquetas permitidas.
pub const MAXIMO: i64 = 3;
const ETIQUETAS: [&str; 3] = ["casa", "oficina", "otro"];

#[derive(Deserialize, Serialize, Clone)]
pub struct UbicacionRow {
    pub id: i64,
    pub etiqueta: String,
    pub nombre: String,
    pub direccion: String,
    pub lat: Option<f64>,
    pub lng: Option<f64>,
}

#[derive(Deserialize)]
pub struct UbicacionEntrada {
    #[serde(default)]
    pub etiqueta: Option<String>,
    pub nombre: String,
    #[serde(default)]
    pub direccion: Option<String>,
    #[serde(default)]
    pub lat: Option<f64>,
    #[serde(default)]
    pub lng: Option<f64>,
}

/// Convierte una fila de D1 en JSON para la app.
pub fn ubicacion_json(u: &UbicacionRow) -> Value {
    json!({
        "id": u.id,
        "etiqueta": u.etiqueta,
        "nombre": u.nombre,
        "direccion": u.direccion,
        "lat": u.lat,
        "lng": u.lng
    })
}

/// Recorta espacios y limita el largo de un texto.
pub fn recortar(texto: &str, maximo: usize) -> String {
    texto.trim().chars().take(maximo).collect()
}

/// Devuelve una etiqueta permitida; si no se reconoce, usa "otro".
pub fn etiqueta_valida(valor: Option<&str>) -> String {
    let e = valor.unwrap_or("otro").trim().to_lowercase();
    ETIQUETAS
        .iter()
        .find(|x| **x == e)
        .map(|x| x.to_string())
        .unwrap_or_else(|| "otro".to_string())
}

/// Valida nombre y coordenadas. Devuelve el nombre limpio o un error.
pub fn validar(
    entrada: &UbicacionEntrada,
    lat: Option<f64>,
    lng: Option<f64>,
) -> std::result::Result<(String, Option<f64>, Option<f64>), &'static str> {
    let nombre = recortar(&entrada.nombre, 40);
    if nombre.is_empty() {
        return Err("Escribe un nombre para la ubicación.");
    }
    match (lat, lng) {
        (Some(la), Some(ln)) if (-90.0..=90.0).contains(&la) && (-180.0..=180.0).contains(&ln) => {
            Ok((nombre, Some(la), Some(ln)))
        }
        (None, None) => Ok((nombre, None, None)),
        _ => Err("Marca un punto válido en el mapa."),
    }
}

/// Busca una ubicación por id y dueño; `None` si no es de ese usuario.
pub async fn pertenece(db: &D1Database, id: i64, usuario_id: i64) -> Result<Option<UbicacionRow>> {
    db.prepare("SELECT id, etiqueta, nombre, direccion, lat, lng FROM ubicaciones WHERE id = ? AND usuario_id = ?")
        .bind(&[JsValue::from_f64(id as f64), JsValue::from_f64(usuario_id as f64)])?
        .first(None)
        .await
}
