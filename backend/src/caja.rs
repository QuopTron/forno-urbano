//! Rutas /api/admin/caja: abrir caja, cerrar con arqueo e historial.
//! Solo el dueño. El efectivo esperado suma los pedidos en efectivo
//! confirmados desde que se abrió la caja.

use serde_json::{json, Value};
use wasm_bindgen::JsValue;
use worker::*;

use crate::caja_datos::{caja_abierta, caja_json, efectivo_desde, CajaRow, CAMPOS};
use crate::gestion_reglas::{validar_cierre, validar_monto_inicial, AbrirEntrada, CerrarEntrada};
use crate::{error_response, json_ok, solo_dueno};

/// GET /api/admin/caja: sesión abierta (o null), efectivo de la sesión y últimos arqueos.
pub async fn estado(req: Request, ctx: RouteContext<()>) -> Result<Response> {
    if let Err(r) = solo_dueno(&req, &ctx.env).await? {
        return Ok(r);
    }
    let db = ctx.env.d1("DB")?;
    let abierta = caja_abierta(&db).await?;
    let efectivo = match &abierta {
        Some(c) => efectivo_desde(&db, &c.abierta_en).await?,
        None => 0,
    };
    let res = db
        .prepare(&format!(
            "SELECT {CAMPOS} FROM caja_sesiones WHERE cerrada_en IS NOT NULL ORDER BY cerrada_en DESC LIMIT 20"
        ))
        .all()
        .await?;
    let filas: Vec<CajaRow> = res.results()?;
    let arqueos: Vec<Value> = filas.iter().map(caja_json).collect();
    json_ok(&json!({
        "abierta": abierta.as_ref().map(caja_json),
        "efectivo_sesion": efectivo,
        "arqueos": arqueos
    }))
}

/// POST /api/admin/caja/abrir: inicia una sesión de caja con su fondo inicial.
pub async fn abrir(mut req: Request, ctx: RouteContext<()>) -> Result<Response> {
    let usuario = match solo_dueno(&req, &ctx.env).await? {
        Ok(u) => u,
        Err(r) => return Ok(r),
    };
    let body: AbrirEntrada = match req.json().await {
        Ok(b) => b,
        Err(_) => return Ok(error_response(400, "Datos inválidos.")),
    };
    let inicial = match validar_monto_inicial(body.monto_inicial.unwrap_or(0)) {
        Ok(v) => v,
        Err(m) => return Ok(error_response(400, m)),
    };
    let db = ctx.env.d1("DB")?;
    if caja_abierta(&db).await?.is_some() {
        return Ok(error_response(400, "La caja ya está abierta. Ciérrala antes de abrir otra."));
    }
    db.prepare("INSERT INTO caja_sesiones (abierta_por, monto_inicial) VALUES (?, ?)")
        .bind(&[
            JsValue::from_f64(usuario.id as f64),
            JsValue::from_f64(inicial as f64),
        ])?
        .run()
        .await?;
    match caja_abierta(&db).await? {
        Some(c) => json_ok(&json!({ "sesion": caja_json(&c) })),
        None => Ok(error_response(500, "No se pudo abrir la caja.")),
    }
}

/// POST /api/admin/caja/cerrar: cierra la caja y guarda el arqueo con la diferencia.
pub async fn cerrar(mut req: Request, ctx: RouteContext<()>) -> Result<Response> {
    let usuario = match solo_dueno(&req, &ctx.env).await? {
        Ok(u) => u,
        Err(r) => return Ok(r),
    };
    let body: CerrarEntrada = match req.json().await {
        Ok(b) => b,
        Err(_) => return Ok(error_response(400, "Datos inválidos.")),
    };
    let (contado, nota) = match validar_cierre(body.monto_contado, &body.nota) {
        Ok(v) => v,
        Err(m) => return Ok(error_response(400, m)),
    };
    let db = ctx.env.d1("DB")?;
    let Some(abierta) = caja_abierta(&db).await? else {
        return Ok(error_response(400, "No hay una caja abierta."));
    };
    let efectivo = efectivo_desde(&db, &abierta.abierta_en).await?;
    let esperado = abierta.monto_inicial + efectivo;
    let diferencia = contado - esperado;
    db.prepare("UPDATE caja_sesiones SET cerrada_por = ?, cerrada_en = datetime('now'), monto_esperado = ?, monto_contado = ?, diferencia = ?, nota = ? WHERE id = ?")
        .bind(&[
            JsValue::from_f64(usuario.id as f64),
            JsValue::from_f64(esperado as f64),
            JsValue::from_f64(contado as f64),
            JsValue::from_f64(diferencia as f64),
            JsValue::from_str(&nota),
            JsValue::from_f64(abierta.id as f64),
        ])?
        .run()
        .await?;
    let fila: Option<CajaRow> = db
        .prepare(&format!("SELECT {CAMPOS} FROM caja_sesiones WHERE id = ?"))
        .bind(&[JsValue::from_f64(abierta.id as f64)])?
        .first(None)
        .await?;
    match fila {
        Some(c) => json_ok(&json!({ "sesion": caja_json(&c), "efectivo_sesion": efectivo })),
        None => Ok(error_response(500, "No se pudo cerrar la caja.")),
    }
}
