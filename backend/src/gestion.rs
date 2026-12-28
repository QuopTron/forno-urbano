//! GET /api/admin/gestion?desde=&hasta=: resumen del negocio en un rango.
//! Junta ganancias, pedidos, egresos por grupo, platos más vendidos,
//! ventas por día y puntos rojos. Solo el dueño.

use std::collections::HashMap;
use serde_json::json;
use wasm_bindgen::JsValue;
use worker::*;

use crate::egresos::EgresoRow;
use crate::ingresos::IngresoRow;
use crate::gestion_calculo::{
    agrupar_egresos, mas_vendidos, por_dia, resumen_ganancias, resumen_pedidos,
};
use crate::gestion_reglas::fecha_valida;
use crate::puntos_rojos::calcular as calcular_puntos;
use crate::{error_response, json_ok, solo_dueno, PedidoRow};

/// Ventas cobradas por cada cuenta del local (dueño y empleados).
#[derive(serde::Deserialize)]
struct VentaEmpleadoRow {
    nombre: String,
    pedidos: i64,
    total: i64,
}

pub async fn resumen(req: Request, ctx: RouteContext<()>) -> Result<Response> {
    if let Err(r) = solo_dueno(&req, &ctx.env).await? {
        return Ok(r);
    }
    let q: HashMap<String, String> = req.query().unwrap_or_default();
    let desde = q.get("desde").cloned().unwrap_or_default();
    let hasta = q.get("hasta").cloned().unwrap_or_default();
    if !fecha_valida(&desde) || !fecha_valida(&hasta) || desde > hasta {
        return Ok(error_response(400, "Indica un rango de fechas válido (desde y hasta)."));
    }
    let db = ctx.env.d1("DB")?;

    // Pedidos del rango (fecha local de Bolivia: UTC-4) y egresos por fecha.
    let res = db
        .prepare("SELECT id, codigo, nombre, telefono, metodo, direccion, notas, items, total, estado, pago_estado, pago_metodo, envio, paga_con, recojo_hora, moto_id, moto_estado, moto_precio, creado_en, actualizado_en, usuario_id FROM pedidos WHERE date(creado_en, '-4 hours') >= ? AND date(creado_en, '-4 hours') <= ? ORDER BY id DESC")
        .bind(&[JsValue::from_str(&desde), JsValue::from_str(&hasta)])?
        .all()
        .await?;
    let pedidos: Vec<PedidoRow> = res.results()?;
    let res = db
        .prepare("SELECT id, grupo, descripcion, monto, fecha, creado_en FROM egresos WHERE fecha >= ? AND fecha <= ? ORDER BY fecha DESC, id DESC")
        .bind(&[JsValue::from_str(&desde), JsValue::from_str(&hasta)])?
        .all()
        .await?;
    let egresos: Vec<EgresoRow> = res.results()?;
    let res = db
        .prepare("SELECT id, descripcion, monto, fecha, creado_en FROM ingresos WHERE fecha >= ? AND fecha <= ? ORDER BY fecha DESC, id DESC")
        .bind(&[JsValue::from_str(&desde), JsValue::from_str(&hasta)])?
        .all()
        .await?;
    let ingresos: Vec<IngresoRow> = res.results()?;
    // Solo las cuentas del local, no los pedidos de los clientes.
    let res = db
        .prepare("SELECT u.nombre AS nombre, COUNT(*) AS pedidos, SUM(p.total) AS total FROM pedidos p JOIN usuarios u ON u.id = p.usuario_id WHERE u.rol IN ('dueno', 'empleado') AND p.estado != 'cancelado' AND date(p.creado_en, '-4 hours') >= ? AND date(p.creado_en, '-4 hours') <= ? GROUP BY p.usuario_id ORDER BY total DESC")
        .bind(&[JsValue::from_str(&desde), JsValue::from_str(&hasta)])?
        .all()
        .await?;
    let por_empleado: Vec<VentaEmpleadoRow> = res.results()?;
    let abiertas: Option<i64> = db
        .prepare("SELECT COUNT(*) AS n FROM caja_sesiones WHERE cerrada_en IS NULL")
        .first(Some("n"))
        .await?;

    let ganancias = resumen_ganancias(&pedidos, &egresos, &ingresos);
    let cobrado = ganancias["cobrado"].as_i64().unwrap_or(0);
    let total_egresos = ganancias["egresos"].as_i64().unwrap_or(0);
    let puntos = calcular_puntos(&pedidos, abiertas.unwrap_or(0) > 0, cobrado, total_egresos);

    json_ok(&json!({
        "desde": desde,
        "hasta": hasta,
        "ganancias": ganancias,
        "pedidos": resumen_pedidos(&pedidos),
        "por_grupo": agrupar_egresos(&egresos),
        "mas_vendidos": mas_vendidos(&pedidos),
        "por_dia": por_dia(&pedidos, &egresos),
        "por_empleado": por_empleado
            .iter()
            .map(|v| json!({
                "nombre": v.nombre,
                "pedidos": v.pedidos,
                "total": v.total
            }))
            .collect::<Vec<_>>(),
        "puntos_rojos": puntos
    }))
}
