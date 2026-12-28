//! POST /api/admin/venta-rapida: cobra en el local sin crear cuenta.
//! El pedido queda como recojo, pagado y entregado, y guarda quién lo vendió
//! para poder ver las ventas por empleado.

use serde::Deserialize;
use serde_json::json;
use wasm_bindgen::JsValue;
use worker::*;

use crate::checkout_reglas::validar_efectivo;
use crate::negocio;
use crate::pedido_reglas::{normalizar, ReglasPedido};
use crate::{
    error_response, json_status, js_opt, listar_productos, pedido_json, pedido_por_codigo, puede,
    usuario_actual, ItemEntrada,
};

/// Lo que manda la app del local al cobrar.
#[derive(Deserialize)]
struct VentaEntrada {
    items: Vec<ItemEntrada>,
    #[serde(default)]
    nombre: Option<String>,
    /// "efectivo" (por defecto) o "qr".
    #[serde(default)]
    pago_metodo: Option<String>,
    /// Efectivo: con cuánto paga el cliente (None = monto exacto).
    #[serde(default)]
    paga_con: Option<i64>,
}

pub async fn crear(mut req: Request, ctx: RouteContext<()>) -> Result<Response> {
    let user = match usuario_actual(&req, &ctx.env).await? {
        Ok(u) => u,
        Err(r) => return Ok(r),
    };
    if !puede(&user, "pedidos.gestionar") {
        return Ok(error_response(403, "No tienes permiso para cobrar ventas."));
    }
    let body: VentaEntrada = match req.json().await {
        Ok(b) => b,
        Err(_) => return Ok(error_response(400, "Datos de la venta inválidos.")),
    };
    if body.items.is_empty() {
        return Ok(error_response(400, "Agrega al menos un producto."));
    }
    let pago_metodo = body
        .pago_metodo
        .as_deref()
        .unwrap_or("efectivo")
        .trim()
        .to_lowercase();
    if pago_metodo != "qr" && pago_metodo != "efectivo" {
        return Ok(error_response(400, "Elige cobrar en efectivo o con QR."));
    }
    let nombre = body
        .nombre
        .as_deref()
        .map(str::trim)
        .filter(|n| !n.is_empty())
        .unwrap_or("Venta en local")
        .to_string();

    let db = ctx.env.d1("DB")?;
    let productos = listar_productos(&db).await?;
    let negocio = negocio::leer_negocio(&db).await?;
    let reglas = ReglasPedido::desde_negocio(&negocio);
    let lineas = match normalizar(&body.items, &productos, &reglas) {
        Ok(l) => l,
        Err(msg) => return Ok(error_response(400, &msg)),
    };
    let mut items_json = Vec::new();
    let mut total: i64 = 0;
    for l in &lineas {
        total += l.subtotal;
        items_json.push(json!({
            "id": l.id,
            "nombre": l.nombre,
            "precio": l.precio,
            "cantidad": l.cantidad,
            "subtotal": l.subtotal,
            "imagen": l.imagen,
            "porciones": l.porciones,
            "aditamentos": l.aditamentos
        }));
    }
    if total <= 0 {
        return Ok(error_response(400, "El total de la venta no es válido."));
    }
    let paga_con = match validar_efectivo(body.paga_con, total) {
        Ok(m) => {
            if pago_metodo == "efectivo" {
                m
            } else {
                None
            }
        }
        Err(msg) => return Ok(error_response(400, &msg)),
    };
    let paga_con_js = match paga_con {
        Some(m) => JsValue::from_f64(m as f64),
        None => JsValue::NULL,
    };

    let codigo = crate::auth::random_code(8);
    db.prepare("INSERT INTO pedidos (codigo, nombre, telefono, metodo, direccion, notas, items, total, estado, pago_estado, pago_metodo, envio, paga_con, recojo_hora, usuario_id) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)")
        .bind(&[
            JsValue::from_str(&codigo),
            JsValue::from_str(&nombre),
            JsValue::from_str(""),
            JsValue::from_str("recojo"),
            JsValue::NULL,
            js_opt(&Some("Venta rápida en el local".to_string())),
            JsValue::from_str(&serde_json::to_string(&items_json)?),
            JsValue::from_f64(total as f64),
            JsValue::from_str("entregado"),
            JsValue::from_str("confirmado"),
            JsValue::from_str(&pago_metodo),
            JsValue::from_f64(0.0),
            paga_con_js,
            JsValue::NULL,
            JsValue::from_f64(user.id as f64),
        ])?
        .run()
        .await?;

    let Some(pedido) = pedido_por_codigo(&db, &codigo).await? else {
        return Ok(error_response(500, "No se pudo guardar la venta."));
    };
    json_status(201, &json!({ "pedido": pedido_json(&pedido, true) }))
}
