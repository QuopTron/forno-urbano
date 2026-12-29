//! GET /api/root/fallos: fallos de la plataforma para root.
//! Incluye pedidos problemáticos (cancelados, pago rechazado, entregados
//! sin pago confirmado, delivery en camino sin moto) y los errores recientes
//! del Worker guardados en la tabla `errores`.

use serde::Deserialize;
use serde_json::json;
use worker::*;

use crate::{json_ok, solo_root, PedidoRow};

#[derive(Deserialize)]
struct ErrorRow {
    id: i64,
    ruta: String,
    metodo: String,
    mensaje: String,
    creado_en: String,
}

/// GET /api/root/fallos
pub async fn listar(req: Request, ctx: RouteContext<()>) -> Result<Response> {
    if let Err(r) = solo_root(&req, &ctx.env).await? {
        return Ok(r);
    }
    let db = ctx.env.d1("DB")?;

    // Pedidos problemáticos.
    let res = db
        .prepare(
            "SELECT id, codigo, nombre, telefono, metodo, direccion, notas, items, total, \
             estado, pago_estado, pago_metodo, envio, paga_con, recojo_hora, moto_id, \
             moto_estado, moto_precio, creado_en, actualizado_en, usuario_id \
             FROM pedidos \
             WHERE estado = 'cancelado' \
                OR pago_estado = 'rechazado' \
                OR (estado = 'entregado' AND pago_estado != 'confirmado') \
                OR (metodo = 'delivery' AND estado IN ('en_camino','listo_recojo') AND moto_id IS NULL) \
             ORDER BY id DESC LIMIT 50",
        )
        .all()
        .await?;
    let rows: Vec<PedidoRow> = res.results()?;
    let mut problemáticos: Vec<serde_json::Value> = Vec::new();
    for p in &rows {
        let motivo = if p.estado == "cancelado" {
            "Cancelado"
        } else if p.pago_estado == "rechazado" {
            "Pago rechazado"
        } else if p.estado == "entregado" && p.pago_estado != "confirmado" {
            "Entregado sin pago confirmado"
        } else {
            "Delivery sin motociclista asignado"
        };
        problemáticos.push(json!({
            "codigo": p.codigo,
            "nombre": p.nombre,
            "estado": p.estado,
            "pago_estado": p.pago_estado,
            "metodo": p.metodo,
            "motivo": motivo,
            "creado_en": p.creado_en,
        }));
    }

    // Errores recientes del Worker.
    let res2 = db
        .prepare("SELECT id, ruta, metodo, mensaje, creado_en FROM errores ORDER BY id DESC LIMIT 50")
        .all()
        .await?;
    let errores: Vec<ErrorRow> = res2.results()?;
    let errores_json: Vec<serde_json::Value> = errores
        .iter()
        .map(|e| {
            json!({
                "id": e.id,
                "ruta": e.ruta,
                "metodo": e.metodo,
                "mensaje": e.mensaje,
                "creado_en": e.creado_en,
            })
        })
        .collect();

    json_ok(&json!({
        "pedidosProblematicos": problemáticos,
        "errores": errores_json,
    }))
}