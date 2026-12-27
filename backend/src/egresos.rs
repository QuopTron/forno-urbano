//! Rutas /api/admin/egresos: el dueño anota sus gastos por grupo.
//! GET lista (con rango opcional), POST crea y DELETE borra. Solo el dueño.

use std::collections::HashMap;
use serde::{Deserialize, Serialize};
use serde_json::{json, Value};
use wasm_bindgen::JsValue;
use worker::*;

use crate::gestion_reglas::{fecha_valida, validar_egreso, EgresoEntrada};
use crate::{error_response, json_ok, json_status, parse_id, solo_dueno};

#[derive(Deserialize, Serialize, Clone)]
pub struct EgresoRow {
    pub id: i64,
    pub grupo: String,
    pub descripcion: String,
    pub monto: i64,
    pub fecha: String,
    pub creado_en: String,
}

fn egreso_json(e: &EgresoRow) -> Value {
    json!({
        "id": e.id,
        "grupo": e.grupo,
        "descripcion": e.descripcion,
        "monto": e.monto,
        "fecha": e.fecha,
        "creado_en": e.creado_en
    })
}

/// GET /api/admin/egresos?desde=&hasta=: gastos del más nuevo al más viejo.
pub async fn listar(req: Request, ctx: RouteContext<()>) -> Result<Response> {
    if let Err(r) = solo_dueno(&req, &ctx.env).await? {
        return Ok(r);
    }
    let q: HashMap<String, String> = req.query().unwrap_or_default();
    let desde = q.get("desde").cloned().unwrap_or_default();
    let hasta = q.get("hasta").cloned().unwrap_or_default();
    let desde_ok = if fecha_valida(&desde) { desde } else { "0000-01-01".into() };
    let hasta_ok = if fecha_valida(&hasta) { hasta } else { "9999-12-31".into() };
    let db = ctx.env.d1("DB")?;
    let res = db
        .prepare("SELECT id, grupo, descripcion, monto, fecha, creado_en FROM egresos WHERE fecha >= ? AND fecha <= ? ORDER BY fecha DESC, id DESC LIMIT 200")
        .bind(&[JsValue::from_str(&desde_ok), JsValue::from_str(&hasta_ok)])?
        .all()
        .await?;
    let filas: Vec<EgresoRow> = res.results()?;
    let lista: Vec<Value> = filas.iter().map(egreso_json).collect();
    json_ok(&json!({ "egresos": lista }))
}

/// POST /api/admin/egresos: guarda un egreso validado.
pub async fn crear(mut req: Request, ctx: RouteContext<()>) -> Result<Response> {
    if let Err(r) = solo_dueno(&req, &ctx.env).await? {
        return Ok(r);
    }
    let body: EgresoEntrada = match req.json().await {
        Ok(b) => b,
        Err(_) => return Ok(error_response(400, "Datos inválidos.")),
    };
    let (grupo, descripcion, fecha) = match validar_egreso(&body) {
        Ok(v) => v,
        Err(m) => return Ok(error_response(400, m)),
    };
    let db = ctx.env.d1("DB")?;
    db.prepare("INSERT INTO egresos (grupo, descripcion, monto, fecha) VALUES (?, ?, ?, ?)")
        .bind(&[
            JsValue::from_str(&grupo),
            JsValue::from_str(&descripcion),
            JsValue::from_f64(body.monto as f64),
            JsValue::from_str(&fecha),
        ])?
        .run()
        .await?;
    let fila: Option<EgresoRow> = db
        .prepare("SELECT id, grupo, descripcion, monto, fecha, creado_en FROM egresos ORDER BY id DESC LIMIT 1")
        .first(None)
        .await?;
    match fila {
        Some(e) => json_status(201, &json!({ "egreso": egreso_json(&e) })),
        None => Ok(error_response(500, "No se pudo guardar el egreso.")),
    }
}

/// PUT /api/admin/egresos/:id: corrige un egreso existente.
pub async fn actualizar(mut req: Request, ctx: RouteContext<()>) -> Result<Response> {
    if let Err(r) = solo_dueno(&req, &ctx.env).await? {
        return Ok(r);
    }
    let Some(id) = parse_id(&ctx, "id") else {
        return Ok(error_response(400, "Egreso inválido."));
    };
    let body: EgresoEntrada = match req.json().await {
        Ok(b) => b,
        Err(_) => return Ok(error_response(400, "Datos inválidos.")),
    };
    let (grupo, descripcion, fecha) = match validar_egreso(&body) {
        Ok(v) => v,
        Err(m) => return Ok(error_response(400, m)),
    };
    let db = ctx.env.d1("DB")?;
    db.prepare("UPDATE egresos SET grupo = ?, descripcion = ?, monto = ?, fecha = ? WHERE id = ?")
        .bind(&[
            JsValue::from_str(&grupo),
            JsValue::from_str(&descripcion),
            JsValue::from_f64(body.monto as f64),
            JsValue::from_str(&fecha),
            JsValue::from_f64(id as f64),
        ])?
        .run()
        .await?;
    let fila: Option<EgresoRow> = db
        .prepare("SELECT id, grupo, descripcion, monto, fecha, creado_en FROM egresos WHERE id = ?")
        .bind(&[JsValue::from_f64(id as f64)])?
        .first(None)
        .await?;
    match fila {
        Some(e) => json_ok(&json!({ "egreso": egreso_json(&e) })),
        None => Ok(error_response(404, "Egreso no encontrado.")),
    }
}

/// DELETE /api/admin/egresos/:id: borra un egreso del dueño.
pub async fn borrar(req: Request, ctx: RouteContext<()>) -> Result<Response> {
    if let Err(r) = solo_dueno(&req, &ctx.env).await? {
        return Ok(r);
    }
    let Some(id) = parse_id(&ctx, "id") else {
        return Ok(error_response(400, "Egreso inválido."));
    };
    let db = ctx.env.d1("DB")?;
    db.prepare("DELETE FROM egresos WHERE id = ?")
        .bind(&[JsValue::from_f64(id as f64)])?
        .run()
        .await?;
    json_ok(&json!({ "ok": true }))
}
