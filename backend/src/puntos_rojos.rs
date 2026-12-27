//! Puntos rojos: avisos automáticos de dónde está fallando el negocio
//! en el período elegido (cancelaciones, pagos rechazados, demoras, caja).

use serde_json::{json, Value};

use crate::gestion_reglas::minutos_entre;
use crate::PedidoRow;

/// Arma la lista de puntos rojos ordenada por gravedad (alto primero).
pub fn calcular(
    pedidos: &[PedidoRow],
    hay_caja_abierta: bool,
    ventas_cobradas: i64,
    total_egresos: i64,
) -> Vec<Value> {
    // (orden, título, detalle): orden 0 = alto, 1 = medio.
    let mut lista: Vec<(u8, String, String)> = Vec::new();
    let total = pedidos.len() as i64;

    let cancelados = pedidos.iter().filter(|p| p.estado == "cancelado").count() as i64;
    if total > 0 && cancelados >= 2 {
        let pct = cancelados * 100 / total;
        if pct >= 25 {
            lista.push((
                if pct >= 50 { 0 } else { 1 },
                "Pedidos cancelados".into(),
                format!("Se cancelaron {cancelados} de {total} pedidos ({pct} %)."),
            ));
        }
    }

    let rechazados = pedidos.iter().filter(|p| p.pago_estado == "rechazado").count() as i64;
    if rechazados > 0 {
        lista.push((
            0,
            "Comprobantes rechazados".into(),
            format!("{rechazados} pedido(s) con pago rechazado. Revisa el comprobante o el efectivo."),
        ));
    }

    let sin_moto = pedidos
        .iter()
        .filter(|p| {
            matches!(p.estado.as_str(), "confirmado" | "en_preparacion")
                && p.metodo == "delivery"
                && p.moto_id.is_none()
        })
        .count() as i64;
    if sin_moto > 0 {
        lista.push((
            1,
            "Delivery sin motociclista".into(),
            format!("{sin_moto} pedido(s) de delivery esperan que asignes un motociclista."),
        ));
    }

    let lentos = pedidos
        .iter()
        .filter(|p| {
            p.estado == "entregado"
                && minutos_entre(&p.creado_en, &p.actualizado_en)
                    .map(|m| m > 90)
                    .unwrap_or(false)
        })
        .count() as i64;
    if lentos > 0 {
        lista.push((
            1,
            "Entregas lentas".into(),
            format!("{lentos} pedido(s) tardaron más de 90 minutos desde que se hicieron hasta la entrega."),
        ));
    }

    let efectivo = pedidos
        .iter()
        .filter(|p| p.estado != "cancelado" && p.pago_metodo == "efectivo")
        .count() as i64;
    if !hay_caja_abierta && efectivo > 0 {
        lista.push((
            1,
            "Caja cerrada".into(),
            format!("Hay {efectivo} pedido(s) en efectivo y la caja está cerrada. Ábrela para cuadrar el efectivo."),
        ));
    }

    if ventas_cobradas == 0 && total_egresos > 0 {
        lista.push((
            0,
            "Egresos sin cobros".into(),
            format!("Anotaste Bs {total_egresos} en egresos y no hay ingresos cobrados en el período."),
        ));
    }

    lista.sort_by_key(|(orden, _, _)| *orden);
    lista
        .into_iter()
        .map(|(orden, titulo, detalle)| {
            json!({
                "nivel": if orden == 0 { "alto" } else { "medio" },
                "titulo": titulo,
                "detalle": detalle
            })
        })
        .collect()
}
