//! Rutas /api/ubicaciones: el cliente con sesión guarda de 1 a 3 lugares
//! (casa, oficina u otro) con su punto en el mapa de Sucre.

use serde_json::{json, Value};
use wasm_bindgen::JsValue;
use worker::*;

use crate::ubicacion_reglas::{
    etiqueta_valida, pertenece, recortar, ubicacion_json, validar, UbicacionEntrada, UbicacionRow,
    MAXIMO,
};
use crate::{error_response, json_ok, json_status, parse_id, usuario_actual, UsuarioRow};

/// Devuelve el usuario con sesión o la respuesta de error ya armada.
async fn con_sesion(req: &Request, env: &Env) -> Result<std::result::Result<UsuarioRow, Response>> {
    usuario_actual(req, env).await
}

/// GET /api/ubicaciones: lista las ubicaciones del usuario con sesión.
pub async fn listar(req: Request, ctx: RouteContext<()>) -> Result<Response> {
    let usuario = match con_sesion(&req, &ctx.env).await? {
        Ok(u) => u,
        Err(r) => return Ok(r),
    };
    let db = ctx.env.d1("DB")?;
    let res = db
        .prepare("SELECT id, etiqueta, nombre, direccion, lat, lng FROM ubicaciones WHERE usuario_id = ? ORDER BY id ASC")
        .bind(&[JsValue::from_f64(usuario.id as f64)])?
        .all()
        .await?;
    let filas: Vec<UbicacionRow> = res.results()?;
    let lista: Vec<Value> = filas.iter().map(ubicacion_json).collect();
    json_ok(&json!({ "ubicaciones": lista }))
}

/// POST /api/ubicaciones: crea una ubicación (máximo 3 por cliente).
pub async fn crear(mut req: Request, ctx: RouteContext<()>) -> Result<Response> {
    let usuario = match con_sesion(&req, &ctx.env).await? {
        Ok(u) => u,
        Err(r) => return Ok(r),
    };
    let body: UbicacionEntrada = match req.json().await {
        Ok(b) => b,
        Err(_) => return Ok(error_response(400, "Datos inválidos.")),
    };
    let db = ctx.env.d1("DB")?;
    let total: Option<i64> = db
        .prepare("SELECT COUNT(*) AS n FROM ubicaciones WHERE usuario_id = ?")
        .bind(&[JsValue::from_f64(usuario.id as f64)])?
        .first(Some("n"))
        .await?;
    if total.unwrap_or(0) >= MAXIMO {
        return Ok(error_response(400, "Ya tienes 3 ubicaciones guardadas. Edita o borra una."));
    }
    let (nombre, lat, lng) = match validar(&body, body.lat, body.lng) {
        Ok(v) => v,
        Err(m) => return Ok(error_response(400, m)),
    };
    let etiqueta = etiqueta_valida(body.etiqueta.as_deref());
    let direccion = recortar(body.direccion.as_deref().unwrap_or(""), 200);
    db.prepare("INSERT INTO ubicaciones (usuario_id, etiqueta, nombre, direccion, lat, lng) VALUES (?, ?, ?, ?, ?, ?)")
        .bind(&[
            JsValue::from_f64(usuario.id as f64),
            JsValue::from_str(&etiqueta),
            JsValue::from_str(&nombre),
            JsValue::from_str(&direccion),
            lat.map(JsValue::from_f64).unwrap_or(JsValue::NULL),
            lng.map(JsValue::from_f64).unwrap_or(JsValue::NULL),
        ])?
        .run()
        .await?;
    let fila: Option<UbicacionRow> = db
        .prepare("SELECT id, etiqueta, nombre, direccion, lat, lng FROM ubicaciones WHERE usuario_id = ? ORDER BY id DESC LIMIT 1")
        .bind(&[JsValue::from_f64(usuario.id as f64)])?
        .first(None)
        .await?;
    match fila {
        Some(u) => json_status(201, &json!({ "ubicacion": ubicacion_json(&u) })),
        None => Ok(error_response(500, "No se pudo guardar la ubicación.")),
    }
}

/// PATCH /api/ubicaciones/:id: edita una ubicación del usuario.
pub async fn editar(mut req: Request, ctx: RouteContext<()>) -> Result<Response> {
    let usuario = match con_sesion(&req, &ctx.env).await? {
        Ok(u) => u,
        Err(r) => return Ok(r),
    };
    let Some(id) = parse_id(&ctx, "id") else {
        return Ok(error_response(400, "Ubicación inválida."));
    };
    let body: UbicacionEntrada = match req.json().await {
        Ok(b) => b,
        Err(_) => return Ok(error_response(400, "Datos inválidos.")),
    };
    let db = ctx.env.d1("DB")?;
    let Some(actual) = pertenece(&db, id, usuario.id).await? else {
        return Ok(error_response(404, "Ubicación no encontrada."));
    };
    let (nombre, lat, lng) = match validar(&body, body.lat.or(actual.lat), body.lng.or(actual.lng)) {
        Ok(v) => v,
        Err(m) => return Ok(error_response(400, m)),
    };
    let etiqueta = match body.etiqueta.as_deref() {
        Some(e) if !e.trim().is_empty() => etiqueta_valida(Some(e)),
        _ => actual.etiqueta.clone(),
    };
    let direccion = recortar(body.direccion.as_deref().unwrap_or(&actual.direccion), 200);
    db.prepare("UPDATE ubicaciones SET etiqueta = ?, nombre = ?, direccion = ?, lat = ?, lng = ?, actualizado_en = datetime('now') WHERE id = ? AND usuario_id = ?")
        .bind(&[
            JsValue::from_str(&etiqueta),
            JsValue::from_str(&nombre),
            JsValue::from_str(&direccion),
            lat.map(JsValue::from_f64).unwrap_or(JsValue::NULL),
            lng.map(JsValue::from_f64).unwrap_or(JsValue::NULL),
            JsValue::from_f64(id as f64),
            JsValue::from_f64(usuario.id as f64),
        ])?
        .run()
        .await?;
    let Some(fila) = pertenece(&db, id, usuario.id).await? else {
        return Ok(error_response(404, "Ubicación no encontrada."));
    };
    json_ok(&json!({ "ubicacion": ubicacion_json(&fila) }))
}

/// DELETE /api/ubicaciones/:id: borra una ubicación del usuario.
pub async fn borrar(req: Request, ctx: RouteContext<()>) -> Result<Response> {
    let usuario = match con_sesion(&req, &ctx.env).await? {
        Ok(u) => u,
        Err(r) => return Ok(r),
    };
    let Some(id) = parse_id(&ctx, "id") else {
        return Ok(error_response(400, "Ubicación inválida."));
    };
    let db = ctx.env.d1("DB")?;
    if pertenece(&db, id, usuario.id).await?.is_none() {
        return Ok(error_response(404, "Ubicación no encontrada."));
    }
    db.prepare("DELETE FROM ubicaciones WHERE id = ? AND usuario_id = ?")
        .bind(&[JsValue::from_f64(id as f64), JsValue::from_f64(usuario.id as f64)])?
        .run()
        .await?;
    json_ok(&json!({ "ok": true }))
}
