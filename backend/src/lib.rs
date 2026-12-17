mod auth;

use auth::{hash_password, random_code, sign_token, verify_token, Claims};
use base64::engine::general_purpose::STANDARD;
use base64::Engine;
use serde::{Deserialize, Serialize};
use serde_json::{json, Value};
use std::collections::HashMap;
use wasm_bindgen::JsValue;
use worker::*;

const MENU_JSON: &str = include_str!("../../data/menu.json");

const ACCIONES: [(&str, &str); 4] = [
    ("pedidos.ver", "Ver pedidos y comprobantes"),
    ("pedidos.gestionar", "Cambiar el estado de los pedidos"),
    ("pagos.confirmar", "Aceptar o rechazar comprobantes de pago"),
    ("qr.gestionar", "Subir el QR y editar los datos de pago"),
];

const ESTADOS_VALIDOS: [&str; 8] = [
    "esperando_pago",
    "pago_en_revision",
    "confirmado",
    "en_preparacion",
    "en_camino",
    "listo_recojo",
    "entregado",
    "cancelado",
];

// ---------- Estructuras ----------

#[derive(Deserialize, Serialize, Clone)]
struct UsuarioRow {
    id: i64,
    nombre: String,
    usuario: String,
    pass_hash: String,
    rol: String,
    permisos: String,
    activo: i64,
    creado_en: String,
}

#[derive(Deserialize, Serialize, Clone)]
struct PedidoRow {
    id: i64,
    codigo: String,
    nombre: String,
    telefono: String,
    metodo: String,
    direccion: Option<String>,
    notas: Option<String>,
    items: String,
    total: i64,
    estado: String,
    pago_estado: String,
    creado_en: String,
    actualizado_en: String,
}

#[derive(Deserialize)]
struct ItemEntrada {
    id: String,
    cantidad: i64,
}

#[derive(Deserialize)]
struct PedidoEntrada {
    items: Vec<ItemEntrada>,
    nombre: String,
    telefono: String,
    metodo: String,
    direccion: Option<String>,
    notas: Option<String>,
    comprobante: Option<String>,
}

#[derive(Deserialize)]
struct ComprobanteEntrada {
    imagen: String,
}

#[derive(Deserialize)]
struct LoginEntrada {
    usuario: String,
    password: String,
}

#[derive(Deserialize)]
struct PedidoPatch {
    estado: Option<String>,
    pago_estado: Option<String>,
}

#[derive(Deserialize)]
struct QrEntrada {
    imagen: String,
}

#[derive(Deserialize)]
struct AjustesEntrada {
    pago_nota: Option<String>,
}

#[derive(Deserialize)]
struct UsuarioEntrada {
    nombre: String,
    usuario: String,
    password: String,
    #[serde(default)]
    permisos: Vec<String>,
}

#[derive(Deserialize)]
struct UsuarioPatch {
    nombre: Option<String>,
    password: Option<String>,
    permisos: Option<Vec<String>>,
    activo: Option<bool>,
}

// ---------- Helpers ----------

fn js_opt(v: &Option<String>) -> JsValue {
    match v {
        Some(s) => JsValue::from_str(s),
        None => JsValue::NULL,
    }
}

fn env_var(env: &Env, name: &str, default: &str) -> String {
    match env.var(name) {
        Ok(v) => v.to_string(),
        Err(_) => default.to_string(),
    }
}

fn error_response(status: u16, msg: &str) -> Response {
    Response::from_json(&json!({ "error": msg }))
        .map(|r| r.with_status(status))
        .unwrap_or_else(|_| Response::empty().unwrap())
}

fn json_ok(v: &Value) -> Result<Response> {
    Response::from_json(v)
}

fn json_status(status: u16, v: &Value) -> Result<Response> {
    Ok(Response::from_json(v)?.with_status(status))
}

fn menu_value() -> Value {
    serde_json::from_str(MENU_JSON).unwrap_or_else(|_| json!({}))
}

fn permisos_de(u: &UsuarioRow) -> Vec<String> {
    serde_json::from_str(&u.permisos).unwrap_or_default()
}

fn puede(u: &UsuarioRow, accion: &str) -> bool {
    u.rol == "dueno" || permisos_de(u).iter().any(|p| p == accion)
}

fn usuario_json(u: &UsuarioRow) -> Value {
    json!({
        "id": u.id,
        "nombre": u.nombre,
        "usuario": u.usuario,
        "rol": u.rol,
        "es_dueno": u.rol == "dueno",
        "activo": u.activo != 0,
        "permisos": permisos_de(u),
        "creado_en": u.creado_en
    })
}

fn acciones_json() -> Value {
    json!(ACCIONES
        .iter()
        .map(|(id, nombre)| json!({ "id": id, "nombre": nombre }))
        .collect::<Vec<_>>())
}

fn limpiar_permisos(lista: &[String]) -> Vec<String> {
    let mut out: Vec<String> = Vec::new();
    for a in lista {
        if ACCIONES.iter().any(|(id, _)| id == a) && !out.contains(a) {
            out.push(a.clone());
        }
    }
    out
}

fn pedido_json(p: &PedidoRow, publico: bool) -> Value {
    let items: Value = serde_json::from_str(&p.items).unwrap_or_else(|_| json!([]));
    let mut v = json!({
        "codigo": p.codigo,
        "nombre": p.nombre,
        "telefono": p.telefono,
        "metodo": p.metodo,
        "direccion": p.direccion,
        "notas": p.notas,
        "items": items,
        "total": p.total,
        "estado": p.estado,
        "pago_estado": p.pago_estado,
        "tiene_comprobante": p.pago_estado != "pendiente",
        "creado_en": p.creado_en,
        "actualizado_en": p.actualizado_en
    });
    if !publico {
        v["id"] = json!(p.id);
    }
    v
}

fn detectar_tipo(bytes: &[u8]) -> &'static str {
    if bytes.len() >= 4 && bytes[0] == 0x89 && bytes[1] == b'P' && bytes[2] == b'N' && bytes[3] == b'G' {
        "image/png"
    } else if bytes.len() >= 3 && bytes[0] == 0xFF && bytes[1] == 0xD8 {
        "image/jpeg"
    } else if bytes.len() >= 12 && &bytes[0..4] == b"RIFF" && &bytes[8..12] == b"WEBP" {
        "image/webp"
    } else {
        "application/octet-stream"
    }
}

fn decode_data_url(s: &str) -> std::result::Result<Vec<u8>, String> {
    let (meta, data) = s.split_once(',').ok_or("Imagen inválida.")?;
    if !meta.starts_with("data:image/") {
        return Err("La imagen debe ser JPG, PNG o WEBP.".into());
    }
    let bytes = STANDARD
        .decode(data.trim())
        .map_err(|_| "No se pudo leer la imagen.".to_string())?;
    if bytes.is_empty() {
        return Err("La imagen está vacía.".into());
    }
    if bytes.len() > 2_500_000 {
        return Err("La imagen es muy pesada (máximo 2.5 MB).".into());
    }
    if detectar_tipo(&bytes) == "application/octet-stream" {
        return Err("Formato de imagen no permitido.".into());
    }
    Ok(bytes)
}

fn image_response(bytes: Vec<u8>) -> Result<Response> {
    let headers = Headers::new();
    headers.set("Content-Type", detectar_tipo(&bytes))?;
    headers.set("Cache-Control", "public, max-age=60")?;
    Ok(Response::from_body(ResponseBody::Body(bytes))?.with_headers(headers))
}

async fn ensure_owner(env: &Env) -> Result<()> {
    let db = env.d1("DB")?;
    let n: Option<i64> = db
        .prepare("SELECT COUNT(*) AS n FROM usuarios")
        .first(Some("n"))
        .await?;
    if n.unwrap_or(0) > 0 {
        return Ok(());
    }
    let pass = env_var(env, "ADMIN_PASSWORD", "forno2026");
    let hash = hash_password("admin", &pass);
    db.prepare(
        "INSERT INTO usuarios (nombre, usuario, pass_hash, rol, permisos, activo) VALUES (?, ?, ?, 'dueno', '[]', 1)",
    )
    .bind(&[
        JsValue::from_str("Dueño"),
        JsValue::from_str("admin"),
        JsValue::from_str(&hash),
    ])?
    .run()
    .await?;
    Ok(())
}

async fn usuario_actual(
    req: &Request,
    env: &Env,
) -> Result<std::result::Result<UsuarioRow, Response>> {
    let Some(header) = req.headers().get("Authorization")? else {
        return Ok(Err(error_response(401, "Falta iniciar sesión.")));
    };
    let token = header.trim().strip_prefix("Bearer ").unwrap_or("").trim();
    if token.is_empty() {
        return Ok(Err(error_response(401, "Falta iniciar sesión.")));
    }
    let secret = env_var(env, "JWT_SECRET", "forno-dev-secret");
    let Some(claims) = verify_token(token, &secret) else {
        return Ok(Err(error_response(401, "Sesión inválida o vencida.")));
    };
    let db = env.d1("DB")?;
    let row: Option<UsuarioRow> = db
        .prepare("SELECT id, nombre, usuario, pass_hash, rol, permisos, activo, creado_en FROM usuarios WHERE id = ?")
        .bind(&[JsValue::from_f64(claims.sub as f64)])?
        .first(None)
        .await?;
    match row {
        Some(u) if u.activo != 0 => Ok(Ok(u)),
        Some(_) => Ok(Err(error_response(403, "Tu usuario está inactivo."))),
        None => Ok(Err(error_response(401, "Usuario no encontrado."))),
    }
}

async fn pedido_por_codigo(db: &D1Database, codigo: &str) -> Result<Option<PedidoRow>> {
    db.prepare("SELECT id, codigo, nombre, telefono, metodo, direccion, notas, items, total, estado, pago_estado, creado_en, actualizado_en FROM pedidos WHERE codigo = ?")
        .bind(&[JsValue::from_str(codigo)])?
        .first(None)
        .await
}

async fn usuario_por_id(db: &D1Database, id: i64) -> Result<Option<UsuarioRow>> {
    db.prepare("SELECT id, nombre, usuario, pass_hash, rol, permisos, activo, creado_en FROM usuarios WHERE id = ?")
        .bind(&[JsValue::from_f64(id as f64)])?
        .first(None)
        .await
}

fn parse_id(ctx: &RouteContext<()>, name: &str) -> Option<i64> {
    ctx.param(name).and_then(|s| s.parse::<i64>().ok())
}

// ---------- Handlers públicos ----------

async fn health(_req: Request, ctx: RouteContext<()>) -> Result<Response> {
    ensure_owner(&ctx.env).await?;
    json_ok(&json!({ "ok": true, "servicio": "forno-urbano-api" }))
}

async fn get_menu(_req: Request, _ctx: RouteContext<()>) -> Result<Response> {
    json_ok(&menu_value())
}

async fn get_config(_req: Request, ctx: RouteContext<()>) -> Result<Response> {
    // Lee todo desde D1 (no toca KV) para ahorrar lecturas del plan gratis.
    let db = ctx.env.d1("DB")?;
    let qr_flag: Option<String> = db
        .prepare("SELECT valor FROM ajustes WHERE clave = 'qr_disponible'")
        .first(Some("valor"))
        .await?;
    let qr_disponible = qr_flag.as_deref() == Some("1");
    let nota: Option<String> = db
        .prepare("SELECT valor FROM ajustes WHERE clave = 'pago_nota'")
        .first(Some("valor"))
        .await?;
    json_ok(&json!({
        "qr_disponible": qr_disponible,
        "pago_nota": nota.unwrap_or_default(),
        "negocio": menu_value().get("negocio").cloned().unwrap_or(Value::Null)
    }))
}

async fn get_qr(_req: Request, ctx: RouteContext<()>) -> Result<Response> {
    let kv = ctx.kv("KV")?;
    match kv.get("qr").bytes().await? {
        Some(bytes) => image_response(bytes),
        None => Ok(error_response(404, "Aún no hay QR de pago configurado.")),
    }
}

async fn crear_pedido(mut req: Request, ctx: RouteContext<()>) -> Result<Response> {
    let body: PedidoEntrada = match req.json().await {
        Ok(b) => b,
        Err(_) => return Ok(error_response(400, "Datos del pedido inválidos.")),
    };
    let nombre = body.nombre.trim().to_string();
    let telefono = body.telefono.trim().to_string();
    let metodo = body.metodo.trim().to_lowercase();
    let direccion = body
        .direccion
        .map(|d| d.trim().to_string())
        .filter(|d| !d.is_empty());
    let notas = body
        .notas
        .map(|d| d.trim().to_string())
        .filter(|d| !d.is_empty());

    if nombre.len() < 2 {
        return Ok(error_response(400, "Escribe tu nombre."));
    }
    if telefono.chars().filter(|c| c.is_ascii_digit()).count() < 6 {
        return Ok(error_response(400, "Escribe un teléfono válido."));
    }
    if metodo != "delivery" && metodo != "recojo" {
        return Ok(error_response(400, "Elige delivery o recojo en el local."));
    }
    if metodo == "delivery" && direccion.is_none() {
        return Ok(error_response(400, "Escribe tu dirección para el delivery."));
    }
    if body.items.is_empty() {
        return Ok(error_response(400, "Tu pedido está vacío."));
    }

    let menu = menu_value();
    let mut catalogo: HashMap<String, (String, i64, String)> = HashMap::new();
    if let Some(arr) = menu["productos"].as_array() {
        for p in arr {
            if let (Some(id), Some(nom), Some(precio)) =
                (p["id"].as_str(), p["nombre"].as_str(), p["precio"].as_i64())
            {
                catalogo.insert(
                    id.to_string(),
                    (
                        nom.to_string(),
                        precio,
                        p["imagen"].as_str().unwrap_or("").to_string(),
                    ),
                );
            }
        }
    }

    // Agrupa cantidades respetando el orden de llegada
    let mut orden: Vec<(String, i64)> = Vec::new();
    for it in &body.items {
        let cant = it.cantidad.clamp(1, 50);
        if let Some(e) = orden.iter_mut().find(|(id, _)| id == &it.id) {
            e.1 = (e.1 + cant).min(50);
        } else {
            orden.push((it.id.clone(), cant));
        }
    }

    let mut items_json: Vec<Value> = Vec::new();
    let mut total: i64 = 0;
    for (id, cantidad) in &orden {
        let Some((nombre_p, precio, imagen)) = catalogo.get(id) else {
            return Ok(error_response(400, "Hay un producto que no existe en el menú."));
        };
        let subtotal = precio * cantidad;
        total += subtotal;
        items_json.push(json!({
            "id": id,
            "nombre": nombre_p,
            "precio": precio,
            "cantidad": cantidad,
            "subtotal": subtotal,
            "imagen": imagen
        }));
    }

    let db = ctx.env.d1("DB")?;
    let kv = ctx.kv("KV")?;
    let codigo = random_code(8);
    let mut pago_estado = "pendiente";
    let mut estado = "esperando_pago";

    if let Some(comp) = &body.comprobante {
        match decode_data_url(comp) {
            Ok(bytes) => {
                kv.put_bytes(&format!("proof:{codigo}"), &bytes)?
                    .execute()
                    .await?;
                pago_estado = "en_revision";
                estado = "pago_en_revision";
            }
            Err(msg) => return Ok(error_response(400, &msg)),
        }
    }

    db.prepare("INSERT INTO pedidos (codigo, nombre, telefono, metodo, direccion, notas, items, total, estado, pago_estado) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)")
        .bind(&[
            JsValue::from_str(&codigo),
            JsValue::from_str(&nombre),
            JsValue::from_str(&telefono),
            JsValue::from_str(&metodo),
            js_opt(&direccion),
            js_opt(&notas),
            JsValue::from_str(&serde_json::to_string(&items_json)?),
            JsValue::from_f64(total as f64),
            JsValue::from_str(estado),
            JsValue::from_str(pago_estado),
        ])?
        .run()
        .await?;

    let Some(pedido) = pedido_por_codigo(&db, &codigo).await? else {
        return Ok(error_response(500, "No se pudo guardar el pedido."));
    };
    json_status(201, &json!({ "pedido": pedido_json(&pedido, true) }))
}

async fn ver_pedido_publico(_req: Request, ctx: RouteContext<()>) -> Result<Response> {
    let Some(codigo) = ctx.param("codigo").cloned() else {
        return Ok(error_response(400, "Código inválido."));
    };
    let db = ctx.env.d1("DB")?;
    match pedido_por_codigo(&db, &codigo).await? {
        Some(p) => json_ok(&json!({ "pedido": pedido_json(&p, true) })),
        None => Ok(error_response(404, "No encontramos ese pedido.")),
    }
}

async fn subir_comprobante(mut req: Request, ctx: RouteContext<()>) -> Result<Response> {
    let Some(codigo) = ctx.param("codigo").cloned() else {
        return Ok(error_response(400, "Código inválido."));
    };
    let body: ComprobanteEntrada = match req.json().await {
        Ok(b) => b,
        Err(_) => return Ok(error_response(400, "Envía la imagen del comprobante.")),
    };
    let db = ctx.env.d1("DB")?;
    let Some(pedido) = pedido_por_codigo(&db, &codigo).await? else {
        return Ok(error_response(404, "No encontramos ese pedido."));
    };
    if pedido.pago_estado == "confirmado" {
        return Ok(error_response(400, "Este pedido ya está confirmado."));
    }
    if pedido.estado == "cancelado" {
        return Ok(error_response(400, "Este pedido está cancelado."));
    }
    let bytes = match decode_data_url(&body.imagen) {
        Ok(b) => b,
        Err(msg) => return Ok(error_response(400, &msg)),
    };
    let kv = ctx.kv("KV")?;
    kv.put_bytes(&format!("proof:{codigo}"), &bytes)?
        .execute()
        .await?;

    let nuevo_estado = if pedido.estado == "esperando_pago" {
        "pago_en_revision"
    } else {
        pedido.estado.as_str()
    };
    db.prepare("UPDATE pedidos SET pago_estado = 'en_revision', estado = ?, actualizado_en = datetime('now') WHERE codigo = ?")
        .bind(&[JsValue::from_str(nuevo_estado), JsValue::from_str(&codigo)])?
        .run()
        .await?;

    let Some(actualizado) = pedido_por_codigo(&db, &codigo).await? else {
        return Ok(error_response(500, "Pedido no encontrado."));
    };
    json_ok(&json!({ "pedido": pedido_json(&actualizado, true) }))
}

// ---------- Auth ----------

async fn login(mut req: Request, ctx: RouteContext<()>) -> Result<Response> {
    ensure_owner(&ctx.env).await?;
    let body: LoginEntrada = match req.json().await {
        Ok(b) => b,
        Err(_) => return Ok(error_response(400, "Datos inválidos.")),
    };
    let usuario_in = body.usuario.trim().to_lowercase();
    if usuario_in.is_empty() || body.password.is_empty() {
        return Ok(error_response(400, "Escribe tu usuario y contraseña."));
    }
    let db = ctx.env.d1("DB")?;
    let row: Option<UsuarioRow> = db
        .prepare("SELECT id, nombre, usuario, pass_hash, rol, permisos, activo, creado_en FROM usuarios WHERE lower(usuario) = ?")
        .bind(&[JsValue::from_str(&usuario_in)])?
        .first(None)
        .await?;
    let Some(user) = row else {
        return Ok(error_response(401, "Usuario o contraseña incorrectos."));
    };
    if hash_password(&user.usuario, &body.password) != user.pass_hash {
        return Ok(error_response(401, "Usuario o contraseña incorrectos."));
    }
    if user.activo == 0 {
        return Ok(error_response(403, "Tu usuario está inactivo."));
    }
    let secret = env_var(&ctx.env, "JWT_SECRET", "forno-dev-secret");
    let exp = auth::now_secs() + 7 * 24 * 3600;
    let token = sign_token(
        &Claims {
            sub: user.id,
            usuario: user.usuario.clone(),
            exp,
        },
        &secret,
    );
    json_ok(&json!({ "token": token, "usuario": usuario_json(&user) }))
}

async fn yo(req: Request, ctx: RouteContext<()>) -> Result<Response> {
    let user = match usuario_actual(&req, &ctx.env).await? {
        Ok(u) => u,
        Err(r) => return Ok(r),
    };
    json_ok(&json!({ "usuario": usuario_json(&user), "acciones": acciones_json() }))
}

// ---------- Admin: pedidos ----------

async fn admin_pedidos(req: Request, ctx: RouteContext<()>) -> Result<Response> {
    let user = match usuario_actual(&req, &ctx.env).await? {
        Ok(u) => u,
        Err(r) => return Ok(r),
    };
    if !puede(&user, "pedidos.ver") {
        return Ok(error_response(403, "No tienes permiso para ver pedidos."));
    }
    let db = ctx.env.d1("DB")?;
    let res = db
        .prepare("SELECT id, codigo, nombre, telefono, metodo, direccion, notas, items, total, estado, pago_estado, creado_en, actualizado_en FROM pedidos ORDER BY id DESC LIMIT 200")
        .all()
        .await?;
    let rows: Vec<PedidoRow> = res.results()?;
    let pedidos: Vec<Value> = rows.iter().map(|p| pedido_json(p, false)).collect();
    json_ok(&json!({ "pedidos": pedidos }))
}

async fn admin_patch_pedido(mut req: Request, ctx: RouteContext<()>) -> Result<Response> {
    let user = match usuario_actual(&req, &ctx.env).await? {
        Ok(u) => u,
        Err(r) => return Ok(r),
    };
    let Some(codigo) = ctx.param("codigo").cloned() else {
        return Ok(error_response(400, "Código inválido."));
    };
    let body: PedidoPatch = match req.json().await {
        Ok(b) => b,
        Err(_) => return Ok(error_response(400, "Datos inválidos.")),
    };
    let db = ctx.env.d1("DB")?;
    let Some(pedido) = pedido_por_codigo(&db, &codigo).await? else {
        return Ok(error_response(404, "Pedido no encontrado."));
    };

    let mut nuevo_estado = pedido.estado.clone();
    let mut nuevo_pago = pedido.pago_estado.clone();
    let mut cambio = false;

    if let Some(pe) = &body.pago_estado {
        if !puede(&user, "pagos.confirmar") {
            return Ok(error_response(403, "No tienes permiso para confirmar pagos."));
        }
        match pe.as_str() {
            "confirmado" => {
                nuevo_pago = "confirmado".into();
                if nuevo_estado == "esperando_pago" || nuevo_estado == "pago_en_revision" {
                    nuevo_estado = "confirmado".into();
                }
            }
            "rechazado" => {
                nuevo_pago = "rechazado".into();
                nuevo_estado = "esperando_pago".into();
            }
            _ => return Ok(error_response(400, "Estado de pago no válido.")),
        }
        cambio = true;
    }

    if let Some(es) = &body.estado {
        if !puede(&user, "pedidos.gestionar") {
            return Ok(error_response(403, "No tienes permiso para cambiar el estado de pedidos."));
        }
        if !ESTADOS_VALIDOS.contains(&es.as_str()) {
            return Ok(error_response(400, "Estado de pedido no válido."));
        }
        nuevo_estado = es.clone();
        cambio = true;
    }

    if !cambio {
        return Ok(error_response(400, "No indicaste qué cambiar."));
    }

    db.prepare("UPDATE pedidos SET estado = ?, pago_estado = ?, actualizado_en = datetime('now') WHERE codigo = ?")
        .bind(&[
            JsValue::from_str(&nuevo_estado),
            JsValue::from_str(&nuevo_pago),
            JsValue::from_str(&codigo),
        ])?
        .run()
        .await?;

    let Some(actualizado) = pedido_por_codigo(&db, &codigo).await? else {
        return Ok(error_response(404, "Pedido no encontrado."));
    };
    json_ok(&json!({ "pedido": pedido_json(&actualizado, false) }))
}

async fn admin_comprobante(req: Request, ctx: RouteContext<()>) -> Result<Response> {
    let user = match usuario_actual(&req, &ctx.env).await? {
        Ok(u) => u,
        Err(r) => return Ok(r),
    };
    if !puede(&user, "pedidos.ver") && !puede(&user, "pagos.confirmar") {
        return Ok(error_response(403, "No tienes permiso para ver comprobantes."));
    }
    let Some(codigo) = ctx.param("codigo").cloned() else {
        return Ok(error_response(400, "Código inválido."));
    };
    let kv = ctx.kv("KV")?;
    match kv.get(&format!("proof:{codigo}")).bytes().await? {
        Some(bytes) => image_response(bytes),
        None => Ok(error_response(404, "Ese pedido no tiene comprobante.")),
    }
}

// ---------- Admin: QR y ajustes ----------

async fn admin_subir_qr(mut req: Request, ctx: RouteContext<()>) -> Result<Response> {
    let user = match usuario_actual(&req, &ctx.env).await? {
        Ok(u) => u,
        Err(r) => return Ok(r),
    };
    if !puede(&user, "qr.gestionar") {
        return Ok(error_response(403, "No tienes permiso para editar el QR."));
    }
    let body: QrEntrada = match req.json().await {
        Ok(b) => b,
        Err(_) => return Ok(error_response(400, "Envía la imagen del QR.")),
    };
    let bytes = match decode_data_url(&body.imagen) {
        Ok(b) => b,
        Err(msg) => return Ok(error_response(400, &msg)),
    };
    let kv = ctx.kv("KV")?;
    kv.put_bytes("qr", &bytes)?.execute().await?;
    let db = ctx.env.d1("DB")?;
    db.prepare("INSERT INTO ajustes (clave, valor) VALUES ('qr_disponible', '1') ON CONFLICT(clave) DO UPDATE SET valor = excluded.valor")
        .run()
        .await?;
    json_ok(&json!({ "ok": true, "qr_disponible": true }))
}

async fn admin_guardar_ajustes(mut req: Request, ctx: RouteContext<()>) -> Result<Response> {
    let user = match usuario_actual(&req, &ctx.env).await? {
        Ok(u) => u,
        Err(r) => return Ok(r),
    };
    if !puede(&user, "qr.gestionar") {
        return Ok(error_response(403, "No tienes permiso para editar los datos de pago."));
    }
    let body: AjustesEntrada = match req.json().await {
        Ok(b) => b,
        Err(_) => return Ok(error_response(400, "Datos inválidos.")),
    };
    let db = ctx.env.d1("DB")?;
    if let Some(nota) = &body.pago_nota {
        let nota = nota.trim();
        if nota.chars().count() > 500 {
            return Ok(error_response(400, "La nota de pago es muy larga (máximo 500 caracteres)."));
        }
        db.prepare("INSERT INTO ajustes (clave, valor) VALUES ('pago_nota', ?) ON CONFLICT(clave) DO UPDATE SET valor = excluded.valor")
            .bind(&[JsValue::from_str(nota)])?
            .run()
            .await?;
    }
    let nota: Option<String> = db
        .prepare("SELECT valor FROM ajustes WHERE clave = 'pago_nota'")
        .first(Some("valor"))
        .await?;
    json_ok(&json!({ "ok": true, "pago_nota": nota.unwrap_or_default() }))
}

// ---------- Admin: usuarios (solo dueño) ----------

async fn admin_listar_usuarios(req: Request, ctx: RouteContext<()>) -> Result<Response> {
    let user = match usuario_actual(&req, &ctx.env).await? {
        Ok(u) => u,
        Err(r) => return Ok(r),
    };
    if user.rol != "dueno" {
        return Ok(error_response(403, "Solo el dueño puede gestionar usuarios."));
    }
    let db = ctx.env.d1("DB")?;
    let res = db
        .prepare("SELECT id, nombre, usuario, pass_hash, rol, permisos, activo, creado_en FROM usuarios ORDER BY id ASC")
        .all()
        .await?;
    let rows: Vec<UsuarioRow> = res.results()?;
    let usuarios: Vec<Value> = rows.iter().map(usuario_json).collect();
    json_ok(&json!({ "usuarios": usuarios, "acciones": acciones_json() }))
}

async fn admin_crear_usuario(mut req: Request, ctx: RouteContext<()>) -> Result<Response> {
    let user = match usuario_actual(&req, &ctx.env).await? {
        Ok(u) => u,
        Err(r) => return Ok(r),
    };
    if user.rol != "dueno" {
        return Ok(error_response(403, "Solo el dueño puede gestionar usuarios."));
    }
    let body: UsuarioEntrada = match req.json().await {
        Ok(b) => b,
        Err(_) => return Ok(error_response(400, "Datos inválidos.")),
    };
    let nombre = body.nombre.trim().to_string();
    let usuario = body.usuario.trim().to_lowercase();
    let password = body.password;
    if nombre.len() < 2 {
        return Ok(error_response(400, "Escribe el nombre."));
    }
    if usuario.len() < 3 || usuario.len() > 24 || !usuario.chars().all(|c| c.is_ascii_alphanumeric() || c == '.' || c == '_') {
        return Ok(error_response(400, "El usuario debe tener de 3 a 24 letras o números, sin espacios."));
    }
    if password.len() < 4 {
        return Ok(error_response(400, "La contraseña debe tener al menos 4 caracteres."));
    }
    let db = ctx.env.d1("DB")?;
    let existe: Option<i64> = db
        .prepare("SELECT id FROM usuarios WHERE lower(usuario) = ?")
        .bind(&[JsValue::from_str(&usuario)])?
        .first(Some("id"))
        .await?;
    if existe.is_some() {
        return Ok(error_response(409, "Ese usuario ya existe."));
    }
    let permisos = limpiar_permisos(&body.permisos);
    let hash = hash_password(&usuario, &password);
    db.prepare("INSERT INTO usuarios (nombre, usuario, pass_hash, rol, permisos, activo) VALUES (?, ?, ?, 'empleado', ?, 1)")
        .bind(&[
            JsValue::from_str(&nombre),
            JsValue::from_str(&usuario),
            JsValue::from_str(&hash),
            JsValue::from_str(&serde_json::to_string(&permisos)?),
        ])?
        .run()
        .await?;
    let row: Option<UsuarioRow> = db
        .prepare("SELECT id, nombre, usuario, pass_hash, rol, permisos, activo, creado_en FROM usuarios WHERE lower(usuario) = ?")
        .bind(&[JsValue::from_str(&usuario)])?
        .first(None)
        .await?;
    match row {
        Some(u) => json_status(201, &json!({ "usuario": usuario_json(&u) })),
        None => Ok(error_response(500, "No se pudo crear el usuario.")),
    }
}

async fn admin_editar_usuario(mut req: Request, ctx: RouteContext<()>) -> Result<Response> {
    let user = match usuario_actual(&req, &ctx.env).await? {
        Ok(u) => u,
        Err(r) => return Ok(r),
    };
    if user.rol != "dueno" {
        return Ok(error_response(403, "Solo el dueño puede gestionar usuarios."));
    }
    let Some(id) = parse_id(&ctx, "id") else {
        return Ok(error_response(400, "Usuario inválido."));
    };
    let body: UsuarioPatch = match req.json().await {
        Ok(b) => b,
        Err(_) => return Ok(error_response(400, "Datos inválidos.")),
    };
    let db = ctx.env.d1("DB")?;
    let Some(actual) = usuario_por_id(&db, id).await? else {
        return Ok(error_response(404, "Usuario no encontrado."));
    };
    if actual.rol == "dueno" {
        return Ok(error_response(400, "El dueño no se puede modificar aquí."));
    }
    let mut nombre = actual.nombre.clone();
    let mut hash = actual.pass_hash.clone();
    let mut permisos = permisos_de(&actual);
    let mut activo = actual.activo;

    if let Some(n) = &body.nombre {
        let n = n.trim();
        if n.len() < 2 {
            return Ok(error_response(400, "Escribe el nombre."));
        }
        nombre = n.to_string();
    }
    if let Some(p) = &body.password {
        if !p.is_empty() {
            if p.len() < 4 {
                return Ok(error_response(400, "La contraseña debe tener al menos 4 caracteres."));
            }
            hash = hash_password(&actual.usuario, p);
        }
    }
    if let Some(ps) = &body.permisos {
        permisos = limpiar_permisos(ps);
    }
    if let Some(a) = body.activo {
        if id == user.id {
            return Ok(error_response(400, "No puedes desactivar tu propio usuario."));
        }
        activo = if a { 1 } else { 0 };
    }

    db.prepare("UPDATE usuarios SET nombre = ?, pass_hash = ?, permisos = ?, activo = ? WHERE id = ?")
        .bind(&[
            JsValue::from_str(&nombre),
            JsValue::from_str(&hash),
            JsValue::from_str(&serde_json::to_string(&permisos)?),
            JsValue::from_f64(activo as f64),
            JsValue::from_f64(id as f64),
        ])?
        .run()
        .await?;

    let Some(updated) = usuario_por_id(&db, id).await? else {
        return Ok(error_response(404, "Usuario no encontrado."));
    };
    json_ok(&json!({ "usuario": usuario_json(&updated) }))
}

async fn admin_borrar_usuario(req: Request, ctx: RouteContext<()>) -> Result<Response> {
    let user = match usuario_actual(&req, &ctx.env).await? {
        Ok(u) => u,
        Err(r) => return Ok(r),
    };
    if user.rol != "dueno" {
        return Ok(error_response(403, "Solo el dueño puede gestionar usuarios."));
    }
    let Some(id) = parse_id(&ctx, "id") else {
        return Ok(error_response(400, "Usuario inválido."));
    };
    let db = ctx.env.d1("DB")?;
    let Some(actual) = usuario_por_id(&db, id).await? else {
        return Ok(error_response(404, "Usuario no encontrado."));
    };
    if actual.rol == "dueno" {
        return Ok(error_response(400, "El dueño no se puede borrar."));
    }
    db.prepare("DELETE FROM usuarios WHERE id = ?")
        .bind(&[JsValue::from_f64(id as f64)])?
        .run()
        .await?;
    json_ok(&json!({ "ok": true }))
}

// ---------- Router ----------

fn router() -> Router<'static, ()> {
    Router::new()
        .get_async("/", |_req, _ctx| async move {
            json_ok(&json!({ "servicio": "forno-urbano-api", "docs": "https://fornourbano.pages.dev" }))
        })
        .get_async("/api/health", health)
        .get_async("/api/menu", get_menu)
        .get_async("/api/config", get_config)
        .get_async("/api/qr", get_qr)
        .post_async("/api/orders", crear_pedido)
        .get_async("/api/orders/:codigo", ver_pedido_publico)
        .post_async("/api/orders/:codigo/comprobante", subir_comprobante)
        .post_async("/api/auth/login", login)
        .get_async("/api/auth/me", yo)
        .get_async("/api/admin/orders", admin_pedidos)
        .patch_async("/api/admin/orders/:codigo", admin_patch_pedido)
        .get_async("/api/admin/orders/:codigo/comprobante", admin_comprobante)
        .post_async("/api/admin/qr", admin_subir_qr)
        .put_async("/api/admin/settings", admin_guardar_ajustes)
        .get_async("/api/admin/users", admin_listar_usuarios)
        .post_async("/api/admin/users", admin_crear_usuario)
        .patch_async("/api/admin/users/:id", admin_editar_usuario)
        .delete_async("/api/admin/users/:id", admin_borrar_usuario)
}

#[event(fetch)]
pub async fn fetch(req: Request, env: Env, _ctx: Context) -> Result<Response> {
    let origin = req
        .headers()
        .get("Origin")?
        .unwrap_or_else(|| "*".to_string());

    let mut res = if req.method() == Method::Options {
        Response::empty()?.with_status(204)
    } else {
        match router().run(req, env).await {
            Ok(r) => r,
            Err(e) => {
                console_error!("Error en la API: {e}");
                error_response(500, "Error interno del servidor.")
            }
        }
    };

    let headers = res.headers_mut();
    let _ = headers.set("Access-Control-Allow-Origin", &origin);
    let _ = headers.set("Vary", "Origin");
    let _ = headers.set(
        "Access-Control-Allow-Methods",
        "GET,POST,PUT,PATCH,DELETE,OPTIONS",
    );
    let _ = headers.set(
        "Access-Control-Allow-Headers",
        "Content-Type,Authorization",
    );
    let _ = headers.set("Access-Control-Max-Age", "86400");
    Ok(res)
}
