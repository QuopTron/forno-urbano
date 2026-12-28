//! Cálculos del resumen de gestión: ganancias, pedidos, egresos por grupo,
//! platos más vendidos y ventas por día.

use std::collections::{BTreeMap, HashMap};
use serde_json::{json, Value};

use crate::egresos::EgresoRow;
use crate::ingresos::IngresoRow;
use crate::gestion_reglas::fecha_local;
use crate::PedidoRow;

/// Un pedido cuenta como venta si no está cancelado ni con pago rechazado.
pub fn es_venta(p: &PedidoRow) -> bool {
    p.estado != "cancelado" && p.pago_estado != "rechazado"
}

/// Un pedido está cobrado si es venta y el pago ya se confirmó.
pub fn esta_cobrado(p: &PedidoRow) -> bool {
    es_venta(p) && p.pago_estado == "confirmado"
}

/// Ganancias del período: ventas, cobrado, por cobrar, egresos y neto.
pub fn resumen_ganancias(
    pedidos: &[PedidoRow],
    egresos: &[EgresoRow],
    ingresos: &[IngresoRow],
) -> Value {
    let ventas: i64 = pedidos.iter().filter(|p| es_venta(p)).map(|p| p.total).sum();
    let cobrado: i64 = pedidos.iter().filter(|p| esta_cobrado(p)).map(|p| p.total).sum();
    let total_egresos: i64 = egresos.iter().map(|e| e.monto).sum();
    let total_ingresos: i64 = ingresos.iter().map(|e| e.monto).sum();
    json!({
        "ventas": ventas,
        "cobrado": cobrado,
        "por_cobrar": ventas - cobrado,
        "ingresos": total_ingresos,
        "egresos": total_egresos,
        "neto": cobrado + total_ingresos - total_egresos
    })
}

/// Cuántos pedidos hay en cada estado y de cada tipo; ticket promedio de ventas.
pub fn resumen_pedidos(pedidos: &[PedidoRow]) -> Value {
    let total = pedidos.len() as i64;
    let entregados = pedidos.iter().filter(|p| p.estado == "entregado").count() as i64;
    let cancelados = pedidos.iter().filter(|p| p.estado == "cancelado").count() as i64;
    let delivery = pedidos.iter().filter(|p| es_venta(p) && p.metodo == "delivery").count() as i64;
    let recojo = pedidos.iter().filter(|p| es_venta(p) && p.metodo == "recojo").count() as i64;
    let ventas: i64 = pedidos.iter().filter(|p| es_venta(p)).map(|p| p.total).sum();
    let con_venta = delivery + recojo;
    let ticket = if con_venta > 0 { ventas / con_venta } else { 0 };
    json!({
        "total": total,
        "entregados": entregados,
        "cancelados": cancelados,
        "delivery": delivery,
        "recojo": recojo,
        "ticket_promedio": ticket
    })
}

/// Top 5 de platos vendidos (cantidad y total), sin contar pedidos cancelados.
pub fn mas_vendidos(pedidos: &[PedidoRow]) -> Vec<Value> {
    let mut mapa: HashMap<String, (i64, i64)> = HashMap::new();
    for p in pedidos.iter().filter(|p| es_venta(p)) {
        let Ok(items) = serde_json::from_str::<Value>(&p.items) else {
            continue;
        };
        for it in items.as_array().into_iter().flatten() {
            let nombre = it["nombre"].as_str().unwrap_or("").trim().to_string();
            if nombre.is_empty() {
                continue;
            }
            let cantidad = it["cantidad"].as_i64().unwrap_or(0);
            let subtotal = it["subtotal"].as_i64().unwrap_or(0);
            let e = mapa.entry(nombre).or_insert((0, 0));
            e.0 += cantidad;
            e.1 += subtotal;
        }
    }
    let mut lista: Vec<(String, i64, i64)> = mapa
        .into_iter()
        .map(|(n, (c, t))| (n, c, t))
        .collect();
    lista.sort_by(|a, b| b.1.cmp(&a.1).then(a.0.cmp(&b.0)));
    lista
        .into_iter()
        .take(5)
        .map(|(nombre, cantidad, total)| json!({ "nombre": nombre, "cantidad": cantidad, "total": total }))
        .collect()
}

/// Totales de egresos agrupados por grupo, del mayor al menor.
pub fn agrupar_egresos(egresos: &[EgresoRow]) -> Vec<Value> {
    let mut mapa: BTreeMap<String, (i64, i64)> = BTreeMap::new();
    for e in egresos {
        let x = mapa.entry(e.grupo.clone()).or_insert((0, 0));
        x.0 += e.monto;
        x.1 += 1;
    }
    let mut lista: Vec<(String, i64, i64)> = mapa
        .into_iter()
        .map(|(g, (t, c))| (g, t, c))
        .collect();
    lista.sort_by(|a, b| b.1.cmp(&a.1).then(a.0.cmp(&b.0)));
    lista
        .into_iter()
        .map(|(grupo, total, cantidad)| json!({ "grupo": grupo, "total": total, "cantidad": cantidad }))
        .collect()
}

/// Ventas y egresos por día (fecha local de Bolivia), en orden de fecha.
pub fn por_dia(pedidos: &[PedidoRow], egresos: &[EgresoRow]) -> Vec<Value> {
    let mut mapa: BTreeMap<String, (i64, i64)> = BTreeMap::new();
    for p in pedidos.iter().filter(|p| es_venta(p)) {
        let fecha = fecha_local(&p.creado_en);
        mapa.entry(fecha).or_insert((0, 0)).0 += p.total;
    }
    for e in egresos {
        mapa.entry(e.fecha.clone()).or_insert((0, 0)).1 += e.monto;
    }
    mapa.into_iter()
        .map(|(fecha, (ventas, egresos))| json!({ "fecha": fecha, "ventas": ventas, "egresos": egresos }))
        .collect()
}
