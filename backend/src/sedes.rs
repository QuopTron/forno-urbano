//! Sedes del local (una o más) con su ubicación en el mapa y su horario.
//! GET /api/sedes es público (solo activas); el resto es del dueño.

use serde::{Deserialize, Serialize};
use serde_json::json;
use wasm_bindgen::JsValue;
use worker::*;

use crate::{error_response, json_ok, json_status, parse_id, solo_dueno, usuario_actual};

#[derive(Deserialize, Serialize, Clone)]
pub struct SedeRow {
    pub id: i64,
    pub nombre: String,
    pub direccion: String,
    pub horario: String,
    pub lat: Option<f64>,
    pub lng: Option<f64>,
    pub activo: i64,
    pub orden: i64,
}

#[derive(Deserialize)]
pub struct SedeEntrada {
    pub nombre: String,
    #[serde(default)]
    pub direccion: Option<String>,
    #[serde(default)]
    pub horario: Option<String>,
    #[serde(default)]
    pub lat: Option<f64>,
    #[serde(default)]
    pub lng: Option<f64>,
    #[serde(default)]
    pub activo: Option<bool>,
}

fn sede_json(s: &SedeRow) -> serde_json::Value {
    json!({
        "id": s.id,
        "nombre": s.nombre,
        "direccion": s.direccion,
        "horario": s.horario,
        "lat": s.lat,
        "lng": s.lng,
        "activo": s.activo != 0,
    })
}

fn recortar(t: &str, max: usize) -> String {
    t.trim().chars().take(max).collect()
}

/// Valida la entrada y devuelve (nombre, direccion, horario).
fn validar(b: &SedeEntrada) -> std::result::Result<(String, String, String), &'static str> {
    let nombre = recortar(&b.nombre, 80);
    if nombre.chars().count() < 2 {
        return Err("Escribe el nombre de la sede.");
    }
    let direccion = recortar(b.direccion.as_deref().unwrap_or(""), 160);
    let horario = recortar(b.horario.as_deref().unwrap_or(""), 120);
    Ok((nombre, direccion, horario))
}

fn coord_valida(lat: Option<f64>, lng: Option<f64>) -> bool {
    match (lat, lng) {
        (Some(a), Some(b)) => (-90.0..=90.0).contains(&a) && (-180.0..=180.0).contains(&b),
        (None, None) => true,
        _ => false,
    }
}

fn js_coord(lat: Option<f64>) -> JsValue {
    lat.map(JsValue::from_f64).unwrap_or(JsValue::NULL)
}

pub async fn listar(_req: Request, ctx: RouteContext<()>) -> Result<Response> {
    let db = ctx.env.d1("DB")?;
    let res = db
        .prepare("SELECT id, nombre, direccion, horario, lat, lng, activo, orden FROM sedes WHERE activo = 1 ORDER BY orden ASC, id ASC")
        .all()
        .await?;
    let filas: Vec<SedeRow> = res.results()?;
    let lista: Vec<serde_json::Value> = filas.iter().map(sede_json).collect();
    json_ok(&json!({ "sedes": lista }))
}

async fn listar_todas(req: &Request, ctx: &RouteContext<()>) -> Result<std::result::Result<Vec<SedeRow>, Response>> {
    if let Err(r) = solo_dueno(req, &ctx.env).await? {
        return Ok(Err(r));
    }
    let db = ctx.env.d1("DB")?;
    let res = db
        .prepare("SELECT id, nombre, direccion, horario, lat, lng, activo, orden FROM sedes ORDER BY orden ASC, id ASC")
        .all()
        .await?;
    Ok(Ok(res.results()?))
}

pub async fn admin_listar(req: Request, ctx: RouteContext<()>) -> Result<Response> {
    match listar_todas(&req, &ctx).await? {
        Ok(filas) => {
            let lista: Vec<serde_json::Value> = filas.iter().map(sede_json).collect();
            json_ok(&json!({ "sedes": lista }))
        }
        Err(r) => Ok(r),
    }
}

pub async fn crear(mut req: Request, ctx: RouteContext<()>) -> Result<Response> {
    if let Err(r) = solo_dueno(&req, &ctx.env).await? {
        return Ok(r);
    }
    let body: SedeEntrada = match req.json().await {
        Ok(b) => b,
        Err(_) => return Ok(error_response(400, "Datos inválidos.")),
    };
    let (nombre, direccion, horario) = match validar(&body) {
        Ok(v) => v,
        Err(m) => return Ok(error_response(400, m)),
    };
    if !coord_valida(body.lat, body.lng) {
        return Ok(error_response(400, "El punto del mapa no es válido."));
    }
    let activo = if body.activo == Some(false) { 0 } else { 1 };
    let db = ctx.env.d1("DB")?;
    db.prepare("INSERT INTO sedes (nombre, direccion, horario, lat, lng, activo) VALUES (?, ?, ?, ?, ?, ?)")
        .bind(&[
            JsValue::from_str(&nombre),
            JsValue::from_str(&direccion),
            JsValue::from_str(&horario),
            js_coord(body.lat),
            js_coord(body.lng),
            JsValue::from_f64(activo as f64),
        ])?
        .run()
        .await?;
    let fila: Option<SedeRow> = db
        .prepare("SELECT id, nombre, direccion, horario, lat, lng, activo, orden FROM sedes ORDER BY id DESC LIMIT 1")
        .first(None)
        .await?;
    match fila {
        Some(s) => json_status(201, &json!({ "sede": sede_json(&s) })),
        None => Ok(error_response(500, "No se pudo guardar la sede.")),
    }
}

pub async fn actualizar(mut req: Request, ctx: RouteContext<()>) -> Result<Response> {
    let usuario = match usuario_actual(&req, &ctx.env).await? {
        Ok(u) => u,
        Err(r) => return Ok(r),
    };
    if usuario.rol != "dueno" {
        return Ok(error_response(403, "Solo el dueño puede cambiar las sedes."));
    }
    let Some(id) = parse_id(&ctx, "id") else {
        return Ok(error_response(400, "Sede inválida."));
    };
    let body: SedeEntrada = match req.json().await {
        Ok(b) => b,
        Err(_) => return Ok(error_response(400, "Datos inválidos.")),
    };
    let (nombre, direccion, horario) = match validar(&body) {
        Ok(v) => v,
        Err(m) => return Ok(error_response(400, m)),
    };
    if !coord_valida(body.lat, body.lng) {
        return Ok(error_response(400, "El punto del mapa no es válido."));
    }
    let activo = if body.activo == Some(false) { 0 } else { 1 };
    let db = ctx.env.d1("DB")?;
    db.prepare("UPDATE sedes SET nombre = ?, direccion = ?, horario = ?, lat = ?, lng = ?, activo = ? WHERE id = ?")
        .bind(&[
            JsValue::from_str(&nombre),
            JsValue::from_str(&direccion),
            JsValue::from_str(&horario),
            js_coord(body.lat),
            js_coord(body.lng),
            JsValue::from_f64(activo as f64),
            JsValue::from_f64(id as f64),
        ])?
        .run()
        .await?;
    let fila: Option<SedeRow> = db
        .prepare("SELECT id, nombre, direccion, horario, lat, lng, activo, orden FROM sedes WHERE id = ?")
        .bind(&[JsValue::from_f64(id as f64)])?
        .first(None)
        .await?;
    match fila {
        Some(s) => json_ok(&json!({ "sede": sede_json(&s) })),
        None => Ok(error_response(404, "Sede no encontrada.")),
    }
}

pub async fn borrar(req: Request, ctx: RouteContext<()>) -> Result<Response> {
    if let Err(r) = solo_dueno(&req, &ctx.env).await? {
        return Ok(r);
    }
    let Some(id) = parse_id(&ctx, "id") else {
        return Ok(error_response(400, "Sede inválida."));
    };
    let db = ctx.env.d1("DB")?;
    db.prepare("DELETE FROM sedes WHERE id = ?")
        .bind(&[JsValue::from_f64(id as f64)])?
        .run()
        .await?;
    json_ok(&json!({ "ok": true }))
}