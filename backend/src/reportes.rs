//! Reportes de errores de la app: los usuarios los envían y root los revisa.

use std::collections::HashMap;
use serde::{Deserialize, Serialize};
use serde_json::{json, Value};
use wasm_bindgen::JsValue;
use worker::*;

use crate::reportes_reglas::{estado_valido, validar_reporte, ReporteCambio, ReporteEntrada};
use crate::{error_response, json_ok, json_status, parse_id, solo_root, usuario_actual};

const CAMPOS: &str = "id, usuario_id, autor, rol, mensaje, pantalla, version, estado, nota, creado_en, resuelto_en";

#[derive(Deserialize, Serialize, Clone)]
pub struct ReporteRow {
    pub id: i64,
    pub usuario_id: Option<i64>,
    pub autor: String,
    pub rol: String,
    pub mensaje: String,
    pub pantalla: String,
    pub version: String,
    pub estado: String,
    pub nota: Option<String>,
    pub creado_en: String,
    pub resuelto_en: Option<String>,
}

fn reporte_json(r: &ReporteRow) -> Value {
    json!({
        "id": r.id, "usuario_id": r.usuario_id, "autor": r.autor, "rol": r.rol,
        "mensaje": r.mensaje, "pantalla": r.pantalla, "version": r.version,
        "estado": r.estado, "nota": r.nota, "creado_en": r.creado_en,
        "resuelto_en": r.resuelto_en
    })
}

async fn por_id(db: &D1Database, id: i64) -> Result<Option<ReporteRow>> {
    db.prepare(&format!("SELECT {CAMPOS} FROM reportes_errores WHERE id = ?"))
        .bind(&[JsValue::from_f64(id as f64)])?
        .first(None)
        .await
}

/// POST /api/reportes: cualquier usuario con sesión reporta un error de la app.
pub async fn crear(mut req: Request, ctx: RouteContext<()>) -> Result<Response> {
    let usuario = match usuario_actual(&req, &ctx.env).await? {
        Ok(u) => u,
        Err(r) => return Ok(r),
    };
    let body: ReporteEntrada = match req.json().await {
        Ok(b) => b,
        Err(_) => return Ok(error_response(400, "Datos inválidos.")),
    };
    let (mensaje, pantalla, version) = match validar_reporte(&body) {
        Ok(v) => v,
        Err(m) => return Ok(error_response(400, m)),
    };
    let db = ctx.env.d1("DB")?;
    db.prepare("INSERT INTO reportes_errores (usuario_id, autor, rol, mensaje, pantalla, version) VALUES (?, ?, ?, ?, ?, ?)")
        .bind(&[
            JsValue::from_f64(usuario.id as f64),
            JsValue::from_str(&usuario.nombre),
            JsValue::from_str(&usuario.rol),
            JsValue::from_str(&mensaje),
            JsValue::from_str(&pantalla),
            JsValue::from_str(&version),
        ])?
        .run()
        .await?;
    let fila: Option<ReporteRow> = db
        .prepare(&format!("SELECT {CAMPOS} FROM reportes_errores ORDER BY id DESC LIMIT 1"))
        .first(None)
        .await?;
    match fila {
        Some(r) => json_status(201, &json!({ "reporte": reporte_json(&r) })),
        None => Ok(error_response(500, "No se pudo guardar el reporte.")),
    }
}

/// GET /api/reportes/mios: los reportes del usuario con sesión, con la nota de root.
pub async fn mios(req: Request, ctx: RouteContext<()>) -> Result<Response> {
    let usuario = match usuario_actual(&req, &ctx.env).await? {
        Ok(u) => u,
        Err(r) => return Ok(r),
    };
    let db = ctx.env.d1("DB")?;
    let res = db
        .prepare(&format!(
            "SELECT {CAMPOS} FROM reportes_errores WHERE usuario_id = ? ORDER BY id DESC LIMIT 20"
        ))
        .bind(&[JsValue::from_f64(usuario.id as f64)])?
        .all()
        .await?;
    let filas: Vec<ReporteRow> = res.results()?;
    let lista: Vec<Value> = filas.iter().map(reporte_json).collect();
    json_ok(&json!({ "reportes": lista }))
}

/// GET /api/root/reportes?estado=: lista de reportes (todos o de un estado).
pub async fn listar(req: Request, ctx: RouteContext<()>) -> Result<Response> {
    if let Err(r) = solo_root(&req, &ctx.env).await? {
        return Ok(r);
    }
    let q: HashMap<String, String> = req.query().unwrap_or_default();
    let pedido = q.get("estado").cloned().unwrap_or_default();
    let estado = if pedido.trim().is_empty() {
        String::new()
    } else {
        match estado_valido(&pedido) {
            Some(e) => e.to_string(),
            None => return Ok(error_response(400, "Estado de reporte no válido.")),
        }
    };
    let db = ctx.env.d1("DB")?;
    let res = if estado.is_empty() {
        db.prepare(&format!("SELECT {CAMPOS} FROM reportes_errores ORDER BY id DESC LIMIT 200"))
            .all()
            .await?
    } else {
        db.prepare(&format!("SELECT {CAMPOS} FROM reportes_errores WHERE estado = ? ORDER BY id DESC LIMIT 200"))
            .bind(&[JsValue::from_str(&estado)])?
            .all()
            .await?
    };
    let filas: Vec<ReporteRow> = res.results()?;
    let lista: Vec<Value> = filas.iter().map(reporte_json).collect();
    json_ok(&json!({ "reportes": lista }))
}

/// PATCH /api/root/reportes/:id: root cambia el estado y anota la respuesta.
pub async fn actualizar(mut req: Request, ctx: RouteContext<()>) -> Result<Response> {
    if let Err(r) = solo_root(&req, &ctx.env).await? {
        return Ok(r);
    }
    let Some(id) = parse_id(&ctx, "id") else {
        return Ok(error_response(400, "Reporte inválido."));
    };
    let body: ReporteCambio = match req.json().await {
        Ok(b) => b,
        Err(_) => return Ok(error_response(400, "Datos inválidos.")),
    };
    let Some(estado) = estado_valido(&body.estado) else {
        return Ok(error_response(400, "Estado de reporte no válido."));
    };
    let nota: String = body.nota.trim().chars().take(500).collect();
    let db = ctx.env.d1("DB")?;
    if por_id(&db, id).await?.is_none() {
        return Ok(error_response(404, "Reporte no encontrado."));
    }
    db.prepare("UPDATE reportes_errores SET estado = ?, nota = ?, resuelto_en = CASE WHEN ? = 'resuelto' THEN datetime('now') ELSE NULL END WHERE id = ?")
        .bind(&[
            JsValue::from_str(estado),
            JsValue::from_str(&nota),
            JsValue::from_str(estado),
            JsValue::from_f64(id as f64),
        ])?
        .run()
        .await?;
    match por_id(&db, id).await? {
        Some(r) => json_ok(&json!({ "reporte": reporte_json(&r) })),
        None => Ok(error_response(500, "No se pudo actualizar el reporte.")),
    }
}
