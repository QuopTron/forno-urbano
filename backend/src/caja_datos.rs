//! Lectura y escritura de la caja: fila, sesión abierta y efectivo de la sesión.

use serde::{Deserialize, Serialize};
use serde_json::{json, Value};
use wasm_bindgen::JsValue;
use worker::*;

pub const CAMPOS: &str = "id, abierta_por, abierta_en, monto_inicial, cerrada_por, cerrada_en, monto_esperado, monto_contado, diferencia, nota";

#[derive(Deserialize, Serialize, Clone)]
pub struct CajaRow {
    pub id: i64,
    pub abierta_por: Option<i64>,
    pub abierta_en: String,
    pub monto_inicial: i64,
    pub cerrada_por: Option<i64>,
    pub cerrada_en: Option<String>,
    pub monto_esperado: Option<i64>,
    pub monto_contado: Option<i64>,
    pub diferencia: Option<i64>,
    pub nota: Option<String>,
}

pub fn caja_json(c: &CajaRow) -> Value {
    json!({
        "id": c.id,
        "abierta_en": c.abierta_en,
        "monto_inicial": c.monto_inicial,
        "cerrada_en": c.cerrada_en,
        "monto_esperado": c.monto_esperado,
        "monto_contado": c.monto_contado,
        "diferencia": c.diferencia,
        "nota": c.nota
    })
}

/// Sesión de caja abierta (cerrada_en IS NULL) o None.
pub async fn caja_abierta(db: &D1Database) -> Result<Option<CajaRow>> {
    db.prepare(&format!(
        "SELECT {CAMPOS} FROM caja_sesiones WHERE cerrada_en IS NULL ORDER BY id DESC LIMIT 1"
    ))
    .first(None)
    .await
}

/// Suma del efectivo cobrado (pago confirmado) desde `desde` (UTC).
pub async fn efectivo_desde(db: &D1Database, desde: &str) -> Result<i64> {
    let total: Option<i64> = db
        .prepare("SELECT COALESCE(SUM(total), 0) AS n FROM pedidos WHERE pago_metodo = 'efectivo' AND pago_estado = 'confirmado' AND estado != 'cancelado' AND COALESCE(pago_confirmado_en, creado_en) >= ?")
        .bind(&[JsValue::from_str(desde)])?
        .first(Some("n"))
        .await?;
    Ok(total.unwrap_or(0))
}
