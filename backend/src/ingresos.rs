//! Rutas /api/admin/ingresos: el dueño anota ingresos manuales.

use std::collections::HashMap;
use serde::{Deserialize, Serialize};
use serde_json::{json, Value};
use wasm_bindgen::JsValue;
use worker::*;

use crate::gestion_reglas::{fecha_valida, IngresoEntrada};
use crate::{error_response, json_ok, json_status, parse_id, solo_dueno};

#[derive(Deserialize, Serialize, Clone)]
pub struct IngresoRow {
    pub id: i64,
    pub descripcion: String,
    pub monto: i64,
    pub fecha: String,
    pub creado_en: String,
}

fn ingreso_json(e: &IngresoRow) -> Value {
    json!({
        "id": e.id,
        "descripcion": e.descripcion,
        "monto": e.monto,
        "fecha": e.fecha,
        "creado_en": e.creado_en
    })
}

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
        .prepare("SELECT id, descripcion, monto, fecha, creado_en FROM ingresos WHERE fecha >= ? AND fecha <= ? ORDER BY fecha DESC, id DESC LIMIT 200")
        .bind(&[JsValue::from_str(&desde_ok), JsValue::from_str(&hasta_ok)])?
        .all()
        .await?;
    let filas: Vec<IngresoRow> = res.results()?;
    let lista: Vec<Value> = filas.iter().map(ingreso_json).collect();
    json_ok(&json!({ "ingresos": lista }))
}

pub async fn crear(mut req: Request, ctx: RouteContext<()>) -> Result<Response> {
    if let Err(r) = solo_dueno(&req, &ctx.env).await? {
        return Ok(r);
    }
    let body: IngresoEntrada = match req.json().await {
        Ok(b) => b,
        Err(_) => return Ok(error_response(400, "Datos inválidos.")),
    };
    let (descripcion, fecha) = match crate::gestion_reglas::validar_ingreso(&body) {
        Ok(v) => v,
        Err(m) => return Ok(error_response(400, m)),
    };
    let db = ctx.env.d1("DB")?;
    db.prepare("INSERT INTO ingresos (descripcion, monto, fecha) VALUES (?, ?, ?)")
        .bind(&[
            JsValue::from_str(&descripcion),
            JsValue::from_f64(body.monto as f64),
            JsValue::from_str(&fecha),
        ])?
        .run()
        .await?;
    let fila: Option<IngresoRow> = db
        .prepare("SELECT id, descripcion, monto, fecha, creado_en FROM ingresos ORDER BY id DESC LIMIT 1")
        .first(None)
        .await?;
    match fila {
        Some(e) => json_status(201, &json!({ "ingreso": ingreso_json(&e) })),
        None => Ok(error_response(500, "No se pudo guardar el ingreso.")),
    }
}

pub async fn actualizar(mut req: Request, ctx: RouteContext<()>) -> Result<Response> {
    if let Err(r) = solo_dueno(&req, &ctx.env).await? {
        return Ok(r);
    }
    let Some(id) = parse_id(&ctx, "id") else {
        return Ok(error_response(400, "Ingreso inválido."));
    };
    let body: IngresoEntrada = match req.json().await {
        Ok(b) => b,
        Err(_) => return Ok(error_response(400, "Datos inválidos.")),
    };
    let (descripcion, fecha) = match crate::gestion_reglas::validar_ingreso(&body) {
        Ok(v) => v,
        Err(m) => return Ok(error_response(400, m)),
    };
    let db = ctx.env.d1("DB")?;
    db.prepare("UPDATE ingresos SET descripcion = ?, monto = ?, fecha = ? WHERE id = ?")
        .bind(&[
            JsValue::from_str(&descripcion),
            JsValue::from_f64(body.monto as f64),
            JsValue::from_str(&fecha),
            JsValue::from_f64(id as f64),
        ])?
        .run()
        .await?;
    let fila: Option<IngresoRow> = db
        .prepare("SELECT id, descripcion, monto, fecha, creado_en FROM ingresos WHERE id = ?")
        .bind(&[JsValue::from_f64(id as f64)])?
        .first(None)
        .await?;
    match fila {
        Some(e) => json_ok(&json!({ "ingreso": ingreso_json(&e) })),
        None => Ok(error_response(404, "Ingreso no encontrado.")),
    }
}

pub async fn borrar(req: Request, ctx: RouteContext<()>) -> Result<Response> {
    if let Err(r) = solo_dueno(&req, &ctx.env).await? {
        return Ok(r);
    }
    let Some(id) = parse_id(&ctx, "id") else {
        return Ok(error_response(400, "Ingreso inválido."));
    };
    let db = ctx.env.d1("DB")?;
    db.prepare("DELETE FROM ingresos WHERE id = ?")
        .bind(&[JsValue::from_f64(id as f64)])?
        .run()
        .await?;
    json_ok(&json!({ "ok": true }))
}
