mod auth;
mod fallos;
mod caja;
mod caja_datos;
mod checkout_reglas;
mod egresos;
mod ingresos;
mod gestion;
mod gestion_calculo;
mod gestion_reglas;
mod menu_reglas;
mod moto_reglas;
mod negocio;
mod pedido_reglas;
mod puntos_rojos;
mod reportes;
mod reportes_reglas;
mod roles;
mod sedes;
mod root;
mod root_usuarios;
mod ubicacion_reglas;
mod ubicaciones;
mod venta_rapida;

use auth::{hash_password, random_code, sign_token, verify_token, Claims};
use base64::engine::general_purpose::STANDARD;
use base64::Engine;
use serde::{Deserialize, Serialize};
use serde_json::{json, Value};
use wasm_bindgen::JsValue;
use worker::*;

const MENU_JSON: &str = include_str!("../../data/menu.json");

const ACCIONES: [(&str, &str); 5] = [
    ("pedidos.ver", "Ver pedidos y comprobantes"),
    ("pedidos.gestionar", "Editar, cambiar estado y borrar pedidos"),
    ("pagos.confirmar", "Aceptar o rechazar comprobantes de pago"),
    ("productos.gestionar", "Crear, editar y borrar productos del menú"),
    ("qr.gestionar", "Subir o quitar el QR y editar los datos de pago"),
];

const ESTADOS_VALIDOS: [&str; 9] = [
    "esperando_pago",
    "pago_en_revision",
    "por_confirmar",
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
    telefono: Option<String>,
    email: Option<String>,
    ci: Option<String>,
    carnet_subido: Option<i64>,
}

#[derive(Deserialize, Serialize, Clone)]
struct ProductoRow {
    id: String,
    nombre: String,
    categoria: String,
    ingredientes: String,
    precio: i64,
    imagen: String,
    destacado: i64,
    revisar: i64,
    orden: i64,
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
    #[serde(default)]
    usuario_id: Option<i64>,
    #[serde(default)]
    pago_metodo: String,
    #[serde(default)]
    envio: i64,
    #[serde(default)]
    paga_con: Option<i64>,
    #[serde(default)]
    recojo_hora: Option<String>,
    #[serde(default)]
    moto_id: Option<i64>,
    #[serde(default)]
    moto_estado: String,
    #[serde(default)]
    moto_precio: Option<i64>,
}

#[derive(Deserialize)]
pub(crate) struct ItemEntrada {
    pub(crate) id: String,
    pub(crate) cantidad: i64,
    /// Porciones elegidas (6 a 8 por defecto); None o 0 = pizza entera.
    #[serde(default)]
    pub(crate) porciones: Option<i64>,
    /// Ids de aditamentos activos que agregó el cliente.
    #[serde(default)]
    pub(crate) aditamentos: Option<Vec<String>>,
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
    /// "qr" (por defecto) o "efectivo".
    #[serde(default)]
    pago_metodo: Option<String>,
    /// Efectivo: con cuánto paga el cliente (None = monto exacto).
    #[serde(default)]
    paga_con: Option<i64>,
    /// Punto de entrega (para calcular el envío por km).
    #[serde(default)]
    lat: Option<f64>,
    #[serde(default)]
    lng: Option<f64>,
    /// Recojo: hora acordada "HH:MM" (None = lo antes posible).
    #[serde(default)]
    recojo_hora: Option<String>,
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
    nombre: Option<String>,
    telefono: Option<String>,
    direccion: Option<String>,
    notas: Option<String>,
    /// Motociclista a asignar (solo delivery abierto).
    moto_id: Option<i64>,
    /// True para quitar al motociclista asignado.
    quitar_moto: Option<bool>,
}

#[derive(Deserialize)]
struct MotoEntrada {
    /// "salir", "llegar" o "entregar".
    accion: Option<String>,
    /// Precio de delivery propio (solo si el dueño lo permite).
    precio: Option<i64>,
}

#[derive(Deserialize)]
struct RegistroEntrada {
    nombre: String,
    password: String,
    #[serde(default)]
    email: Option<String>,
    #[serde(default)]
    telefono: Option<String>,
}

#[derive(Deserialize)]
struct PerfilPatch {
    nombre: Option<String>,
    telefono: Option<String>,
    email: Option<String>,
    password: Option<String>,
}

#[derive(Deserialize)]
struct ProductoNuevo {
    #[serde(default)]
    id: Option<String>,
    nombre: String,
    #[serde(default)]
    categoria: Option<String>,
    #[serde(default)]
    ingredientes: Vec<String>,
    precio: i64,
    #[serde(default)]
    imagen: Option<String>,
    #[serde(default)]
    destacado: Option<bool>,
}

#[derive(Deserialize)]
struct ProductoPatch {
    nombre: Option<String>,
    categoria: Option<String>,
    ingredientes: Option<Vec<String>>,
    precio: Option<i64>,
    imagen: Option<String>,
    destacado: Option<bool>,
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
    #[serde(default)]
    rol: Option<String>,
    #[serde(default)]
    telefono: Option<String>,
    #[serde(default)]
    ci: Option<String>,
    #[serde(default)]
    carnet: Option<String>,
}

#[derive(Deserialize)]
struct UsuarioPatch {
    nombre: Option<String>,
    password: Option<String>,
    permisos: Option<Vec<String>>,
    activo: Option<bool>,
    telefono: Option<String>,
    #[serde(default)]
    ci: Option<String>,
    #[serde(default)]
    carnet: Option<String>,
}

// ---------- Helpers ----------

pub(crate) fn js_opt(v: &Option<String>) -> JsValue {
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
        "es_cliente": u.rol == "cliente",
        "es_motociclista": u.rol == "motociclista",
        "es_root": u.rol == "root",
        "telefono": u.telefono,
        "email": u.email,
        "ci": u.ci.clone().unwrap_or_default(),
        "carnet_subido": u.carnet_subido.unwrap_or(0) != 0,
        "activo": u.activo != 0,
        "permisos": permisos_de(u),
        "creado_en": u.creado_en
    })
}

fn producto_json(p: &ProductoRow) -> Value {
    let ingredientes: Vec<String> = serde_json::from_str(&p.ingredientes).unwrap_or_default();
    json!({
        "id": p.id,
        "nombre": p.nombre,
        "categoria": p.categoria,
        "ingredientes": ingredientes,
        "precio": p.precio,
        "imagen": p.imagen,
        "destacado": p.destacado != 0,
        "revisar": p.revisar != 0
    })
}

fn limpiar_ingredientes(lista: &[String]) -> Vec<String> {
    let mut out: Vec<String> = Vec::new();
    for i in lista {
        let t = i.trim();
        if !t.is_empty() && t.chars().count() <= 60 && !out.iter().any(|x| x == t) {
            out.push(t.to_string());
        }
        if out.len() >= 20 {
            break;
        }
    }
    out
}

fn slugify(s: &str) -> String {
    let mut out = String::new();
    let mut last_dash = true;
    for c in s.to_lowercase().chars() {
        if c.is_ascii_alphanumeric() {
            out.push(c);
            last_dash = false;
        } else if !last_dash {
            out.push('-');
            last_dash = true;
        }
        if out.len() >= 40 {
            break;
        }
    }
    let out = out.trim_matches('-').to_string();
    if out.is_empty() { "producto".to_string() } else { out }
}

fn normalizar_categoria(c: &str) -> String {
    let c = c.trim().to_lowercase();
    if c == "slice" { "slice".to_string() } else { "pizzas".to_string() }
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

pub(crate) fn pedido_json(p: &PedidoRow, publico: bool) -> Value {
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
        "pago_metodo": if p.pago_metodo.is_empty() { "qr" } else { p.pago_metodo.as_str() },
        "envio": p.envio,
        "paga_con": p.paga_con,
        "recojo_hora": p.recojo_hora,
        "moto_id": p.moto_id,
        "moto_estado": p.moto_estado,
        "moto_precio": p.moto_precio,
        // La venta rápida del local se cobra en el mostrador, sin comprobante.
        "tiene_comprobante": p.notas.as_deref() != Some("Venta rápida en el local")
            && p.pago_metodo != "efectivo"
            && p.pago_estado != "pendiente",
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

async fn seed_productos(db: &D1Database) -> Result<()> {
    let n: Option<i64> = db
        .prepare("SELECT COUNT(*) AS n FROM productos")
        .first(Some("n"))
        .await?;
    if n.unwrap_or(0) > 0 {
        return Ok(());
    }
    let menu = menu_value();
    if let Some(arr) = menu["productos"].as_array() {
        for (i, p) in arr.iter().enumerate() {
            let Some(id) = p["id"].as_str() else { continue };
            let nombre = p["nombre"].as_str().unwrap_or(id);
            let categoria = p["categoria"].as_str().unwrap_or("pizzas");
            let precio = p["precio"].as_i64().unwrap_or(0);
            let imagen = p["imagen"].as_str().unwrap_or("");
            let destacado = if p["destacado"].as_bool().unwrap_or(false) { 1 } else { 0 };
            let revisar = if p["revisar"].as_bool().unwrap_or(false) { 1 } else { 0 };
            let ingredientes: Vec<String> = p["ingredientes"]
                .as_array()
                .map(|a| {
                    a.iter()
                        .filter_map(|x| x.as_str().map(|s| s.to_string()))
                        .collect()
                })
                .unwrap_or_default();
            db.prepare("INSERT OR IGNORE INTO productos (id, nombre, categoria, ingredientes, precio, imagen, destacado, revisar, orden) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)")
                .bind(&[
                    JsValue::from_str(id),
                    JsValue::from_str(nombre),
                    JsValue::from_str(categoria),
                    JsValue::from_str(&serde_json::to_string(&ingredientes)?),
                    JsValue::from_f64(precio as f64),
                    JsValue::from_str(imagen),
                    JsValue::from_f64(destacado as f64),
                    JsValue::from_f64(revisar as f64),
                    JsValue::from_f64(i as f64),
                ])?
                .run()
                .await?;
        }
    }
    Ok(())
}

async fn ensure_owner(env: &Env) -> Result<()> {
    let db = env.d1("DB")?;
    let n: Option<i64> = db
        .prepare("SELECT COUNT(*) AS n FROM usuarios")
        .first(Some("n"))
        .await?;
    if n.unwrap_or(0) == 0 {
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
    }
    seed_productos(&db).await?;
    roles::asegurar_root(env).await?;
    Ok(())
}

pub(crate) async fn listar_productos(db: &D1Database) -> Result<Vec<ProductoRow>> {
    let res = db
        .prepare("SELECT id, nombre, categoria, ingredientes, precio, imagen, destacado, revisar, orden FROM productos ORDER BY orden ASC, rowid ASC")
        .all()
        .await?;
    res.results()
}

async fn producto_por_id(db: &D1Database, id: &str) -> Result<Option<ProductoRow>> {
    db.prepare("SELECT id, nombre, categoria, ingredientes, precio, imagen, destacado, revisar, orden FROM productos WHERE id = ?")
        .bind(&[JsValue::from_str(id)])?
        .first(None)
        .await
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
        .prepare("SELECT id, nombre, usuario, pass_hash, rol, permisos, activo, creado_en, telefono, email, ci, carnet_subido FROM usuarios WHERE id = ?")
        .bind(&[JsValue::from_f64(claims.sub as f64)])?
        .first(None)
        .await?;
    match row {
        Some(u) if u.activo != 0 => Ok(Ok(u)),
        Some(_) => Ok(Err(error_response(403, "Tu usuario está inactivo."))),
        None => Ok(Err(error_response(401, "Usuario no encontrado."))),
    }
}

/// Igual que `usuario_actual`, pero exige el rol dueño (gestión y caja).
pub(crate) async fn solo_dueno(
    req: &Request,
    env: &Env,
) -> Result<std::result::Result<UsuarioRow, Response>> {
    let usuario = match usuario_actual(req, env).await? {
        Ok(u) => u,
        Err(r) => return Ok(Err(r)),
    };
    if usuario.rol != "dueno" {
        return Ok(Err(error_response(403, "Solo el dueño puede ver esta sección.")));
    }
    Ok(Ok(usuario))
}

/// Igual que `usuario_actual`, pero exige el rol root (plataforma).
pub(crate) async fn solo_root(
    req: &Request,
    env: &Env,
) -> Result<std::result::Result<UsuarioRow, Response>> {
    let usuario = match usuario_actual(req, env).await? {
        Ok(u) => u,
        Err(r) => return Ok(Err(r)),
    };
    if usuario.rol != "root" {
        return Ok(Err(error_response(
            403,
            "Solo el administrador de la plataforma puede ver esta sección.",
        )));
    }
    Ok(Ok(usuario))
}

pub(crate) async fn pedido_por_codigo(db: &D1Database, codigo: &str) -> Result<Option<PedidoRow>> {
    db.prepare("SELECT id, codigo, nombre, telefono, metodo, direccion, notas, items, total, estado, pago_estado, pago_metodo, envio, paga_con, recojo_hora, moto_id, moto_estado, moto_precio, creado_en, actualizado_en, usuario_id FROM pedidos WHERE codigo = ?")
        .bind(&[JsValue::from_str(codigo)])?
        .first(None)
        .await
}

async fn usuario_por_id(db: &D1Database, id: i64) -> Result<Option<UsuarioRow>> {
    db.prepare("SELECT id, nombre, usuario, pass_hash, rol, permisos, activo, creado_en, telefono, email, ci, carnet_subido FROM usuarios WHERE id = ?")
        .bind(&[JsValue::from_f64(id as f64)])?
        .first(None)
        .await
}

fn es_staff(u: &UsuarioRow) -> bool {
    u.rol != "cliente"
}

fn pedido_visible(user: &UsuarioRow, pedido: &PedidoRow) -> bool {
    user.rol == "dueno"
        || pedido.usuario_id == Some(user.id)
        || (es_staff(user) && puede(user, "pedidos.ver"))
}

fn parse_id(ctx: &RouteContext<()>, name: &str) -> Option<i64> {
    ctx.param(name).and_then(|s| s.parse::<i64>().ok())
}

// ---------- Handlers públicos ----------

async fn health(_req: Request, ctx: RouteContext<()>) -> Result<Response> {
    ensure_owner(&ctx.env).await?;
    json_ok(&json!({ "ok": true, "servicio": "forno-urbano-api" }))
}

async fn get_menu(_req: Request, ctx: RouteContext<()>) -> Result<Response> {
    let db = ctx.env.d1("DB")?;
    let mut rows = listar_productos(&db).await?;
    if rows.is_empty() {
        seed_productos(&db).await?;
        rows = listar_productos(&db).await?;
    }
    let productos: Vec<Value> = rows.iter().map(producto_json).collect();
    let promociones: Vec<Value> = rows
        .iter()
        .filter(|p| p.categoria == "slice")
        .map(|p| {
            let ing: Vec<String> = serde_json::from_str(&p.ingredientes).unwrap_or_default();
            json!({
                "id": p.id,
                "nombre": p.nombre,
                "precio": p.precio,
                "descripcion": if ing.is_empty() {
                    "El sabor de siempre, en un solo slice.".to_string()
                } else {
                    format!("{}.", ing.join(" · "))
                },
                "llamado": "¡Ven por tu slice!"
            })
        })
        .collect();
    let base = menu_value();
    json_ok(&json!({
        "version": 2,
        "actualizado": base["actualizado"],
        "negocio": negocio::leer_negocio(&db).await?,
        "promociones": promociones,
        "productos": productos
    }))
}

async fn get_product_image(_req: Request, ctx: RouteContext<()>) -> Result<Response> {
    let Some(id) = ctx.param("id").cloned() else {
        return Ok(error_response(400, "Producto inválido."));
    };
    let kv = ctx.kv("KV")?;
    match kv.get(&format!("product_img:{id}")).bytes().await? {
        Some(bytes) => image_response(bytes),
        None => Ok(error_response(404, "Ese producto no tiene imagen.")),
    }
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
        "negocio": negocio::leer_negocio(&db).await?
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
    let user = match usuario_actual(&req, &ctx.env).await? {
        Ok(u) => u,
        Err(r) => return Ok(r),
    };
    let body: PedidoEntrada = match req.json().await {
        Ok(b) => b,
        Err(_) => return Ok(error_response(400, "Datos del pedido inválidos.")),
    };
    let nombre = if body.nombre.trim().is_empty() {
        user.nombre.clone()
    } else {
        body.nombre.trim().to_string()
    };
    let telefono = if body.telefono.trim().is_empty() {
        user.telefono.clone().unwrap_or_default()
    } else {
        body.telefono.trim().to_string()
    };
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
    let pago_metodo = body
        .pago_metodo
        .as_deref()
        .unwrap_or("qr")
        .trim()
        .to_lowercase();
    if pago_metodo != "qr" && pago_metodo != "efectivo" {
        return Ok(error_response(400, "Elige pagar con QR o en efectivo."));
    }
    // La hora de recojo solo aplica al recojo; en delivery se ignora.
    let recojo_hora = if metodo == "recojo" {
        match checkout_reglas::validar_recojo_hora(body.recojo_hora.as_deref()) {
            Ok(h) => h,
            Err(msg) => return Ok(error_response(400, &msg)),
        }
    } else {
        None
    };

    // Arma las líneas con porciones y aditamentos (reglas de pedido_reglas.rs).
    let db = ctx.env.d1("DB")?;
    let productos = listar_productos(&db).await?;
    let negocio = negocio::leer_negocio(&db).await?;
    let reglas = pedido_reglas::ReglasPedido::desde_negocio(&negocio);
    let lineas = match pedido_reglas::normalizar(&body.items, &productos, &reglas) {
        Ok(l) => l,
        Err(msg) => return Ok(error_response(400, &msg)),
    };
    let mut items_json: Vec<Value> = Vec::new();
    let mut subtotal_items: i64 = 0;
    for l in &lineas {
        subtotal_items += l.subtotal;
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

    // 2) Envío: solo en delivery; se calcula con las reglas del dueño.
    let envio = if metodo == "delivery" {
        let reglas_envio = checkout_reglas::ReglasEnvio::desde_negocio(&negocio);
        let coords = match (
            body.lat,
            body.lng,
            negocio["mapa"]["lat"].as_f64(),
            negocio["mapa"]["lng"].as_f64(),
        ) {
            (Some(lat), Some(lng), Some(lat_local), Some(lng_local))
                if (-90.0..=90.0).contains(&lat) && (-180.0..=180.0).contains(&lng) =>
            {
                Some(checkout_reglas::distancia_km(lat_local, lng_local, lat, lng))
            }
            _ => None,
        };
        reglas_envio.precio_para(coords)
    } else {
        0
    };
    let total = subtotal_items + envio;

    let kv = ctx.kv("KV")?;
    let codigo = random_code(8);
    let mut pago_estado = "pendiente";
    let mut estado = "esperando_pago";
    let mut paga_con: Option<i64> = None;

    if pago_metodo == "efectivo" {
        // Efectivo: sin comprobante; el local confirma y cobra al entregar.
        paga_con = match checkout_reglas::validar_efectivo(body.paga_con, total) {
            Ok(m) => m,
            Err(msg) => return Ok(error_response(400, &msg)),
        };
        estado = "por_confirmar";
    } else if let Some(comp) = &body.comprobante {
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

    let paga_con_js = match paga_con {
        Some(m) => JsValue::from_f64(m as f64),
        None => JsValue::NULL,
    };
    db.prepare("INSERT INTO pedidos (codigo, nombre, telefono, metodo, direccion, notas, items, total, estado, pago_estado, pago_metodo, envio, paga_con, recojo_hora, usuario_id) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)")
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
            JsValue::from_str(&pago_metodo),
            JsValue::from_f64(envio as f64),
            paga_con_js,
            js_opt(&recojo_hora),
            JsValue::from_f64(user.id as f64),
        ])?
        .run()
        .await?;

    let Some(pedido) = pedido_por_codigo(&db, &codigo).await? else {
        return Ok(error_response(500, "No se pudo guardar el pedido."));
    };
    json_status(201, &json!({ "pedido": pedido_json(&pedido, true) }))
}

async fn ver_pedido_publico(req: Request, ctx: RouteContext<()>) -> Result<Response> {
    let user = match usuario_actual(&req, &ctx.env).await? {
        Ok(u) => u,
        Err(r) => return Ok(r),
    };
    let Some(codigo) = ctx.param("codigo").cloned() else {
        return Ok(error_response(400, "Código inválido."));
    };
    let db = ctx.env.d1("DB")?;
    match pedido_por_codigo(&db, &codigo).await? {
        Some(p) if pedido_visible(&user, &p) => {
            json_ok(&json!({ "pedido": pedido_json(&p, true) }))
        }
        Some(_) => Ok(error_response(403, "Ese pedido no es tuyo.")),
        None => Ok(error_response(404, "No encontramos ese pedido.")),
    }
}

async fn mis_pedidos(req: Request, ctx: RouteContext<()>) -> Result<Response> {
    let user = match usuario_actual(&req, &ctx.env).await? {
        Ok(u) => u,
        Err(r) => return Ok(r),
    };
    let db = ctx.env.d1("DB")?;
    let res = db
        .prepare("SELECT id, codigo, nombre, telefono, metodo, direccion, notas, items, total, estado, pago_estado, pago_metodo, envio, paga_con, recojo_hora, moto_id, moto_estado, moto_precio, creado_en, actualizado_en, usuario_id FROM pedidos WHERE usuario_id = ? ORDER BY id DESC LIMIT 50")
        .bind(&[JsValue::from_f64(user.id as f64)])?
        .all()
        .await?;
    let rows: Vec<PedidoRow> = res.results()?;
    let pedidos: Vec<Value> = rows.iter().map(|p| pedido_json(p, true)).collect();
    json_ok(&json!({ "pedidos": pedidos }))
}

async fn subir_comprobante(mut req: Request, ctx: RouteContext<()>) -> Result<Response> {
    let user = match usuario_actual(&req, &ctx.env).await? {
        Ok(u) => u,
        Err(r) => return Ok(r),
    };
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
    let permitido = user.rol == "dueno"
        || pedido.usuario_id == Some(user.id)
        || (es_staff(&user) && puede(&user, "pagos.confirmar"));
    if !permitido {
        return Ok(error_response(403, "Ese pedido no es tuyo."));
    }
    if pedido.pago_estado == "confirmado" {
        return Ok(error_response(400, "Este pedido ya está confirmado."));
    }
    if pedido.estado == "cancelado" {
        return Ok(error_response(400, "Este pedido está cancelado."));
    }
    if pedido.pago_metodo == "efectivo" {
        return Ok(error_response(
            400,
            "Este pedido se paga en efectivo; no necesita comprobante.",
        ));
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
        .prepare("SELECT id, nombre, usuario, pass_hash, rol, permisos, activo, creado_en, telefono, email, ci, carnet_subido FROM usuarios WHERE lower(usuario) = ? OR lower(email) = ?")
        .bind(&[JsValue::from_str(&usuario_in), JsValue::from_str(&usuario_in)])?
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

fn validar_usuario_usuario(usuario: &str) -> std::result::Result<(), &'static str> {
    if usuario.len() < 3 || usuario.len() > 24
        || !usuario.chars().all(|c| c.is_ascii_alphanumeric() || c == '.' || c == '_')
    {
        return Err("El usuario debe tener de 3 a 24 letras o números, sin espacios.");
    }
    Ok(())
}

/// Valida un correo sencillo y lo devuelve en minúsculas.
fn validar_email(email: &str) -> std::result::Result<String, &'static str> {
    let e = email.trim().to_lowercase();
    let partes: Vec<&str> = e.split('@').collect();
    if e.len() < 5
        || e.len() > 120
        || partes.len() != 2
        || partes[0].is_empty()
        || partes[1].is_empty()
        || !partes[1].contains('.')
        || e.chars().any(|c| c.is_whitespace())
    {
        return Err("Escribe un correo válido.");
    }
    Ok(e)
}

fn telefono_limpio(t: &str) -> String {
    t.chars().filter(|c| c.is_ascii_digit() || *c == '+' || *c == ' ').collect::<String>().trim().to_string()
}

fn token_para(user: &UsuarioRow, env: &Env) -> String {
    let secret = env_var(env, "JWT_SECRET", "forno-dev-secret");
    let exp = auth::now_secs() + 7 * 24 * 3600;
    sign_token(
        &Claims {
            sub: user.id,
            usuario: user.usuario.clone(),
            exp,
        },
        &secret,
    )
}

async fn registro(mut req: Request, ctx: RouteContext<()>) -> Result<Response> {
    ensure_owner(&ctx.env).await?;
    let body: RegistroEntrada = match req.json().await {
        Ok(b) => b,
        Err(_) => return Ok(error_response(400, "Datos inválidos.")),
    };
    let nombre = body.nombre.trim().to_string();
    let email = match validar_email(body.email.as_deref().unwrap_or("")) {
        Ok(e) => e,
        Err(m) => return Ok(error_response(400, m)),
    };
    let telefono = telefono_limpio(&body.telefono.unwrap_or_default());
    if nombre.len() < 2 {
        return Ok(error_response(400, "Escribe tu nombre."));
    }
    if body.password.len() < 4 {
        return Ok(error_response(400, "La contraseña debe tener al menos 4 caracteres."));
    }
    if telefono.chars().filter(|c| c.is_ascii_digit()).count() < 6 {
        return Ok(error_response(400, "Escribe un teléfono válido."));
    }
    let db = ctx.env.d1("DB")?;
    let repetido: Option<i64> = db
        .prepare("SELECT id FROM usuarios WHERE lower(email) = ?")
        .bind(&[JsValue::from_str(&email)])?
        .first(Some("id"))
        .await?;
    if repetido.is_some() {
        return Ok(error_response(409, "Ese correo ya tiene una cuenta. Inicia sesión."));
    }
    // El usuario interno sale del correo; si ya existe se le agrega un sufijo.
    let base: String = email
        .split('@')
        .next()
        .unwrap_or("cliente")
        .chars()
        .filter(|c| c.is_ascii_alphanumeric() || *c == '.' || *c == '_')
        .take(18)
        .collect();
    let mut usuario = if base.len() < 3 { "cliente".to_string() } else { base };
    let existe: Option<i64> = db
        .prepare("SELECT id FROM usuarios WHERE lower(usuario) = ?")
        .bind(&[JsValue::from_str(&usuario)])?
        .first(Some("id"))
        .await?;
    if existe.is_some() {
        let corte = usuario.len().min(16);
        usuario = format!("{}{}", &usuario[..corte], random_code(4).to_lowercase());
    }
    let hash = hash_password(&usuario, &body.password);
    db.prepare("INSERT INTO usuarios (nombre, usuario, pass_hash, rol, permisos, activo, telefono, email) VALUES (?, ?, ?, 'cliente', '[]', 1, ?, ?)")
        .bind(&[
            JsValue::from_str(&nombre),
            JsValue::from_str(&usuario),
            JsValue::from_str(&hash),
            JsValue::from_str(&telefono),
            JsValue::from_str(&email),
        ])?
        .run()
        .await?;
    let row: Option<UsuarioRow> = db
        .prepare("SELECT id, nombre, usuario, pass_hash, rol, permisos, activo, creado_en, telefono, email, ci, carnet_subido FROM usuarios WHERE lower(usuario) = ?")
        .bind(&[JsValue::from_str(&usuario)])?
        .first(None)
        .await?;
    match row {
        Some(u) => {
            let token = token_para(&u, &ctx.env);
            json_status(201, &json!({ "token": token, "usuario": usuario_json(&u) }))
        }
        None => Ok(error_response(500, "No se pudo crear la cuenta.")),
    }
}

async fn yo(req: Request, ctx: RouteContext<()>) -> Result<Response> {
    let user = match usuario_actual(&req, &ctx.env).await? {
        Ok(u) => u,
        Err(r) => return Ok(r),
    };
    // El dueño ve todas las acciones; el empleado solo las que le dieron.
    let permisos = permisos_de(&user);
    let acciones: Vec<Value> = ACCIONES
        .iter()
        .filter(|(id, _)| user.rol == "dueno" || permisos.iter().any(|p| p == id))
        .map(|(id, nombre)| json!({ "id": id, "nombre": nombre }))
        .collect();
    json_ok(&json!({ "usuario": usuario_json(&user), "acciones": acciones }))
}

async fn actualizar_perfil(mut req: Request, ctx: RouteContext<()>) -> Result<Response> {
    let user = match usuario_actual(&req, &ctx.env).await? {
        Ok(u) => u,
        Err(r) => return Ok(r),
    };
    let body: PerfilPatch = match req.json().await {
        Ok(b) => b,
        Err(_) => return Ok(error_response(400, "Datos inválidos.")),
    };
    let db = ctx.env.d1("DB")?;
    let mut nombre = user.nombre.clone();
    let mut telefono = user.telefono.clone();
    let mut email = user.email.clone();
    let mut hash = user.pass_hash.clone();
    if let Some(n) = &body.nombre {
        let n = n.trim();
        if n.len() < 2 {
            return Ok(error_response(400, "Escribe tu nombre."));
        }
        nombre = n.to_string();
    }
    if let Some(t) = &body.telefono {
        let t = telefono_limpio(t);
        if !t.is_empty() && t.chars().filter(|c| c.is_ascii_digit()).count() < 6 {
            return Ok(error_response(400, "Escribe un teléfono válido."));
        }
        telefono = if t.is_empty() { None } else { Some(t) };
    }
    // Por ahora el correo se cambia directo; con SMTP se pedirá un código.
    if let Some(correo) = &body.email {
        let nuevo = match validar_email(correo) {
            Ok(e) => e,
            Err(m) => return Ok(error_response(400, m)),
        };
        let repetido: Option<i64> = db
            .prepare("SELECT id FROM usuarios WHERE lower(email) = ? AND id != ?")
            .bind(&[JsValue::from_str(&nuevo), JsValue::from_f64(user.id as f64)])?
            .first(Some("id"))
            .await?;
        if repetido.is_some() {
            return Ok(error_response(409, "Ese correo ya está en uso."));
        }
        email = Some(nuevo);
    }
    if let Some(p) = &body.password {
        if !p.is_empty() {
            if p.len() < 4 {
                return Ok(error_response(400, "La contraseña debe tener al menos 4 caracteres."));
            }
            hash = hash_password(&user.usuario, p);
        }
    }
    db.prepare("UPDATE usuarios SET nombre = ?, telefono = ?, pass_hash = ?, email = ? WHERE id = ?")
        .bind(&[
            JsValue::from_str(&nombre),
            js_opt(&telefono),
            JsValue::from_str(&hash),
            js_opt(&email),
            JsValue::from_f64(user.id as f64),
        ])?
        .run()
        .await?;
    let Some(updated) = usuario_por_id(&db, user.id).await? else {
        return Ok(error_response(404, "Usuario no encontrado."));
    };
    json_ok(&json!({ "usuario": usuario_json(&updated) }))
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
        .prepare("SELECT id, codigo, nombre, telefono, metodo, direccion, notas, items, total, estado, pago_estado, pago_metodo, envio, paga_con, recojo_hora, moto_id, moto_estado, moto_precio, creado_en, actualizado_en, usuario_id FROM pedidos ORDER BY id DESC LIMIT 200")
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
    let mut nuevo_nombre = pedido.nombre.clone();
    let mut nuevo_telefono = pedido.telefono.clone();
    let mut nueva_direccion = pedido.direccion.clone();
    let mut nuevas_notas = pedido.notas.clone();
    let mut cambio_datos = false;
    let mut nuevo_moto_id = pedido.moto_id;
    let mut nuevo_moto_estado = pedido.moto_estado.clone();
    let mut cambio_moto = false;

    if body.nombre.is_some() || body.telefono.is_some() || body.direccion.is_some() || body.notas.is_some() {
        if !puede(&user, "pedidos.gestionar") {
            return Ok(error_response(403, "No tienes permiso para editar pedidos."));
        }
        if let Some(n) = &body.nombre {
            let n = n.trim();
            if n.len() < 2 {
                return Ok(error_response(400, "Escribe el nombre del cliente."));
            }
            nuevo_nombre = n.to_string();
        }
        if let Some(t) = &body.telefono {
            let t = telefono_limpio(t);
            if t.chars().filter(|c| c.is_ascii_digit()).count() < 6 {
                return Ok(error_response(400, "Escribe un teléfono válido."));
            }
            nuevo_telefono = t;
        }
        if let Some(d) = &body.direccion {
            let d = d.trim();
            nueva_direccion = if d.is_empty() { None } else { Some(d.to_string()) };
        }
        if let Some(n) = &body.notas {
            let n = n.trim();
            nuevas_notas = if n.is_empty() { None } else { Some(n.to_string()) };
        }
        cambio_datos = true;
    }

    if let Some(pe) = &body.pago_estado {
        if !puede(&user, "pagos.confirmar") {
            return Ok(error_response(403, "No tienes permiso para confirmar pagos."));
        }
        match pe.as_str() {
            "confirmado" => {
                nuevo_pago = "confirmado".into();
                if nuevo_estado == "esperando_pago"
                    || nuevo_estado == "pago_en_revision"
                    || nuevo_estado == "por_confirmar"
                {
                    nuevo_estado = "confirmado".into();
                }
            }
            "rechazado" => {
                nuevo_pago = "rechazado".into();
                // En efectivo no hay comprobante que rehacer: se cancela.
                nuevo_estado = if pedido.pago_metodo == "efectivo" {
                    "cancelado".into()
                } else {
                    "esperando_pago".into()
                };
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

    // Motociclista asignado: solo pedidos de delivery abiertos.
    if body.moto_id.is_some() || body.quitar_moto == Some(true) {
        if !puede(&user, "pedidos.gestionar") {
            return Ok(error_response(403, "No tienes permiso para asignar pedidos."));
        }
        if pedido.metodo != "delivery" {
            return Ok(error_response(
                400,
                "Solo los pedidos de delivery se asignan a un motociclista.",
            ));
        }
        if pedido.estado == "cancelado" || pedido.estado == "entregado" {
            return Ok(error_response(400, "Ese pedido ya está cerrado."));
        }
        if body.quitar_moto == Some(true) {
            nuevo_moto_id = None;
            nuevo_moto_estado = String::new();
        } else if let Some(mid) = body.moto_id {
            let Some(moto) = usuario_por_id(&db, mid).await? else {
                return Ok(error_response(404, "Ese motociclista no existe."));
            };
            if moto.rol != "motociclista" || moto.activo == 0 {
                return Ok(error_response(400, "Elige un motociclista activo."));
            }
            if nuevo_moto_id != Some(mid) {
                nuevo_moto_id = Some(mid);
                nuevo_moto_estado = "asignado".into();
            }
        }
        cambio_moto = true;
    }

    if !cambio && !cambio_datos && !cambio_moto {
        return Ok(error_response(400, "No indicaste qué cambiar."));
    }

    let moto_id_js = match nuevo_moto_id {
        Some(id) => JsValue::from_f64(id as f64),
        None => JsValue::NULL,
    };
    // pago_confirmado_en se fija la primera vez que el pago pasa a confirmado (lo usa la caja).
    db.prepare("UPDATE pedidos SET estado = ?, pago_estado = ?, nombre = ?, telefono = ?, direccion = ?, notas = ?, moto_id = ?, moto_estado = ?, actualizado_en = datetime('now'), pago_confirmado_en = CASE WHEN ? = 'confirmado' AND pago_confirmado_en IS NULL THEN datetime('now') ELSE pago_confirmado_en END WHERE codigo = ?")
        .bind(&[
            JsValue::from_str(&nuevo_estado),
            JsValue::from_str(&nuevo_pago),
            JsValue::from_str(&nuevo_nombre),
            JsValue::from_str(&nuevo_telefono),
            js_opt(&nueva_direccion),
            js_opt(&nuevas_notas),
            moto_id_js,
            JsValue::from_str(&nuevo_moto_estado),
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

async fn admin_borrar_pedido(req: Request, ctx: RouteContext<()>) -> Result<Response> {
    let user = match usuario_actual(&req, &ctx.env).await? {
        Ok(u) => u,
        Err(r) => return Ok(r),
    };
    if !puede(&user, "pedidos.gestionar") {
        return Ok(error_response(403, "No tienes permiso para borrar pedidos."));
    }
    let Some(codigo) = ctx.param("codigo").cloned() else {
        return Ok(error_response(400, "Código inválido."));
    };
    let db = ctx.env.d1("DB")?;
    let Some(pedido) = pedido_por_codigo(&db, &codigo).await? else {
        return Ok(error_response(404, "Pedido no encontrado."));
    };
    db.prepare("DELETE FROM pedidos WHERE codigo = ?")
        .bind(&[JsValue::from_str(&codigo)])?
        .run()
        .await?;
    if pedido.pago_estado != "pendiente" {
        if let Ok(kv) = ctx.kv("KV") {
            let _ = kv.delete(&format!("proof:{codigo}")).await;
        }
    }
    json_ok(&json!({ "ok": true }))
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

// ---------- Cocina y motociclista (Fase 5) ----------

/// GET /api/admin/motos: motociclistas activos para asignar pedidos.
async fn admin_motos(req: Request, ctx: RouteContext<()>) -> Result<Response> {
    let user = match usuario_actual(&req, &ctx.env).await? {
        Ok(u) => u,
        Err(r) => return Ok(r),
    };
    if !puede(&user, "pedidos.gestionar") {
        return Ok(error_response(403, "No tienes permiso para asignar pedidos."));
    }
    let db = ctx.env.d1("DB")?;
    let res = db
        .prepare("SELECT id, nombre, usuario, pass_hash, rol, permisos, activo, creado_en, telefono, email, ci, carnet_subido FROM usuarios WHERE rol = 'motociclista' AND activo = 1 ORDER BY nombre ASC")
        .all()
        .await?;
    let rows: Vec<UsuarioRow> = res.results()?;
    let motos: Vec<Value> = rows
        .iter()
        .map(|u| json!({ "id": u.id, "nombre": u.nombre, "telefono": u.telefono }))
        .collect();
    json_ok(&json!({ "motos": motos }))
}

/// GET /api/moto/pedidos: pedidos de delivery asignados al motociclista.
async fn moto_pedidos(req: Request, ctx: RouteContext<()>) -> Result<Response> {
    let user = match usuario_actual(&req, &ctx.env).await? {
        Ok(u) => u,
        Err(r) => return Ok(r),
    };
    if user.rol != "motociclista" {
        return Ok(error_response(403, "Solo el motociclista ve sus pedidos."));
    }
    let db = ctx.env.d1("DB")?;
    let res = db
        .prepare("SELECT id, codigo, nombre, telefono, metodo, direccion, notas, items, total, estado, pago_estado, pago_metodo, envio, paga_con, recojo_hora, moto_id, moto_estado, moto_precio, creado_en, actualizado_en, usuario_id FROM pedidos WHERE moto_id = ? AND metodo = 'delivery' AND estado != 'cancelado' ORDER BY id DESC LIMIT 50")
        .bind(&[JsValue::from_f64(user.id as f64)])?
        .all()
        .await?;
    let rows: Vec<PedidoRow> = res.results()?;
    let pedidos: Vec<Value> = rows.iter().map(|p| pedido_json(p, true)).collect();
    json_ok(&json!({ "pedidos": pedidos }))
}

/// PATCH /api/moto/pedidos/:codigo: avance (salir/llegar/entregar) y precio.
async fn moto_accion(mut req: Request, ctx: RouteContext<()>) -> Result<Response> {
    let user = match usuario_actual(&req, &ctx.env).await? {
        Ok(u) => u,
        Err(r) => return Ok(r),
    };
    if user.rol != "motociclista" {
        return Ok(error_response(
            403,
            "Solo el motociclista puede actualizar sus pedidos.",
        ));
    }
    let Some(codigo) = ctx.param("codigo").cloned() else {
        return Ok(error_response(400, "Código inválido."));
    };
    let body: MotoEntrada = match req.json().await {
        Ok(b) => b,
        Err(_) => return Ok(error_response(400, "Datos inválidos.")),
    };
    let db = ctx.env.d1("DB")?;
    let Some(pedido) = pedido_por_codigo(&db, &codigo).await? else {
        return Ok(error_response(404, "Pedido no encontrado."));
    };
    if pedido.moto_id != Some(user.id) {
        return Ok(error_response(403, "Este pedido no está asignado a ti."));
    }
    if pedido.estado == "cancelado" {
        return Ok(error_response(400, "Este pedido está cancelado."));
    }
    let mut nuevo_estado = pedido.estado.clone();
    let mut nuevo_moto_estado = pedido.moto_estado.clone();
    let mut nuevo_precio = pedido.moto_precio;
    let mut cambio = false;

    if let Some(precio) = body.precio {
        let negocio = negocio::leer_negocio(&db).await?;
        if !negocio["moto_precio_activo"].as_bool().unwrap_or(true) {
            return Ok(error_response(
                403,
                "El dueño no habilitó el precio de delivery propio.",
            ));
        }
        match moto_reglas::validar_precio_moto(precio) {
            Ok(p) => {
                nuevo_precio = Some(p);
                cambio = true;
            }
            Err(msg) => return Ok(error_response(400, msg)),
        }
    }
    if let Some(accion) = body.accion.as_deref() {
        let accion = accion.trim().to_lowercase();
        match moto_reglas::transicion_moto(&pedido.estado, &pedido.moto_estado, &accion) {
            Ok((e, me)) => {
                nuevo_estado = e.to_string();
                nuevo_moto_estado = me.to_string();
                cambio = true;
            }
            Err(msg) => return Ok(error_response(400, msg)),
        }
    }
    if !cambio {
        return Ok(error_response(400, "No indicaste qué cambiar."));
    }

    let precio_js = match nuevo_precio {
        Some(p) => JsValue::from_f64(p as f64),
        None => JsValue::NULL,
    };
    db.prepare("UPDATE pedidos SET estado = ?, moto_estado = ?, moto_precio = ?, actualizado_en = datetime('now') WHERE codigo = ?")
        .bind(&[
            JsValue::from_str(&nuevo_estado),
            JsValue::from_str(&nuevo_moto_estado),
            precio_js,
            JsValue::from_str(&codigo),
        ])?
        .run()
        .await?;
    let Some(actualizado) = pedido_por_codigo(&db, &codigo).await? else {
        return Ok(error_response(404, "Pedido no encontrado."));
    };
    json_ok(&json!({ "pedido": pedido_json(&actualizado, true) }))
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

async fn admin_borrar_qr(req: Request, ctx: RouteContext<()>) -> Result<Response> {
    let user = match usuario_actual(&req, &ctx.env).await? {
        Ok(u) => u,
        Err(r) => return Ok(r),
    };
    if !puede(&user, "qr.gestionar") {
        return Ok(error_response(403, "No tienes permiso para editar el QR."));
    }
    let kv = ctx.kv("KV")?;
    let _ = kv.delete("qr").await;
    let db = ctx.env.d1("DB")?;
    db.prepare("INSERT INTO ajustes (clave, valor) VALUES ('qr_disponible', '0') ON CONFLICT(clave) DO UPDATE SET valor = excluded.valor")
        .run()
        .await?;
    json_ok(&json!({ "ok": true, "qr_disponible": false }))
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
        .prepare("SELECT id, nombre, usuario, pass_hash, rol, permisos, activo, creado_en, telefono, email, ci, carnet_subido FROM usuarios WHERE rol != 'root' ORDER BY id ASC")
        .all()
        .await?;
    let rows: Vec<UsuarioRow> = res.results()?;
    let usuarios: Vec<Value> = rows.iter().map(usuario_json).collect();
    json_ok(&json!({ "usuarios": usuarios, "acciones": acciones_json() }))
}

/// Número de carnet del motociclista: letras y números, 5 a 15 caracteres.
fn normalizar_ci(valor: Option<&String>) -> std::result::Result<String, String> {
    let t = valor.map(|v| v.trim().to_uppercase()).unwrap_or_default();
    if t.is_empty() {
        return Ok(String::new());
    }
    if !(5..=15).contains(&t.chars().count()) {
        return Err("El carnet debe tener entre 5 y 15 caracteres.".into());
    }
    if !t.chars().all(|c| c.is_ascii_alphanumeric() || c == '-' || c == ' ') {
        return Err("El carnet solo lleva letras y números.".into());
    }
    Ok(t)
}

/// Guarda la foto del carnet en KV con la clave carnet:<id>.
async fn guardar_carnet(
    kv: &worker::KvStore,
    id: i64,
    imagen: &str,
) -> std::result::Result<(), String> {
    let bytes = decode_data_url(imagen)?;
    kv.put_bytes(&format!("carnet:{id}"), &bytes)
        .map_err(|_| "No se pudo guardar el carnet.".to_string())?
        .execute()
        .await
        .map_err(|_| "No se pudo guardar el carnet.".to_string())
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
    let Some(rol) = roles::rol_creable(body.rol.as_deref()) else {
        return Ok(error_response(400, "Ese rol no se puede asignar."));
    };
    let telefono = telefono_limpio(&body.telefono.unwrap_or_default());
    let telefono = if telefono.is_empty() { None } else { Some(telefono) };
    if nombre.len() < 2 {
        return Ok(error_response(400, "Escribe el nombre."));
    }
    if let Err(msg) = validar_usuario_usuario(&usuario) {
        return Ok(error_response(400, msg));
    }
    if password.len() < 4 {
        return Ok(error_response(400, "La contraseña debe tener al menos 4 caracteres."));
    }
    if let Some(t) = &telefono {
        if t.chars().filter(|c| c.is_ascii_digit()).count() < 6 {
            return Ok(error_response(400, "Escribe un teléfono válido."));
        }
    }
    let ci = match normalizar_ci(body.ci.as_ref()) {
        Ok(c) => c,
        Err(msg) => return Ok(error_response(400, &msg)),
    };
    if rol == "motociclista" && ci.is_empty() {
        return Ok(error_response(400, "Escribe el carnet del motociclista."));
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
    let permisos = if rol == "cliente" { Vec::new() } else { limpiar_permisos(&body.permisos) };
    let hash = hash_password(&usuario, &password);
    db.prepare("INSERT INTO usuarios (nombre, usuario, pass_hash, rol, permisos, activo, telefono, ci) VALUES (?, ?, ?, ?, ?, 1, ?, ?)")
        .bind(&[
            JsValue::from_str(&nombre),
            JsValue::from_str(&usuario),
            JsValue::from_str(&hash),
            JsValue::from_str(rol),
            JsValue::from_str(&serde_json::to_string(&permisos)?),
            js_opt(&telefono),
            JsValue::from_str(&ci),
        ])?
        .run()
        .await?;
    let mut row: Option<UsuarioRow> = db
        .prepare("SELECT id, nombre, usuario, pass_hash, rol, permisos, activo, creado_en, telefono, email, ci, carnet_subido FROM usuarios WHERE lower(usuario) = ?")
        .bind(&[JsValue::from_str(&usuario)])?
        .first(None)
        .await?;
    // La foto del carnet se guarda aparte, con el id del usuario nuevo.
    if let (Some(carnet), Some(u)) = (&body.carnet, &row) {
        if !carnet.trim().is_empty() {
            let kv = ctx.kv("KV")?;
            if let Err(msg) = guardar_carnet(&kv, u.id, carnet).await {
                return Ok(error_response(400, &msg));
            }
            db.prepare("UPDATE usuarios SET carnet_subido = 1 WHERE id = ?")
                .bind(&[JsValue::from_f64(u.id as f64)])?
                .run()
                .await?;
            row = usuario_por_id(&db, u.id).await?;
        }
    }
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
    if roles::es_rol_plataforma(&actual.rol) {
        return Ok(error_response(400, "Ese usuario es de la plataforma."));
    }
    let mut nombre = actual.nombre.clone();
    let mut hash = actual.pass_hash.clone();
    let mut permisos = permisos_de(&actual);
    let mut activo = actual.activo;
    let mut telefono = actual.telefono.clone();
    let mut ci = actual.ci.clone().unwrap_or_default();
    let mut carnet_nuevo = false;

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
    if let Some(t) = &body.telefono {
        let t = telefono_limpio(t);
        if !t.is_empty() && t.chars().filter(|c| c.is_ascii_digit()).count() < 6 {
            return Ok(error_response(400, "Escribe un teléfono válido."));
        }
        telefono = if t.is_empty() { None } else { Some(t) };
    }
    if let Some(valor) = &body.ci {
        match normalizar_ci(Some(valor)) {
            Ok(c) => ci = c,
            Err(msg) => return Ok(error_response(400, &msg)),
        }
    }
    if let Some(imagen) = &body.carnet {
        if !imagen.trim().is_empty() {
            let kv = ctx.kv("KV")?;
            if let Err(msg) = guardar_carnet(&kv, id, imagen).await {
                return Ok(error_response(400, &msg));
            }
            carnet_nuevo = true;
        }
    }
    if let Some(ps) = &body.permisos {
        if actual.rol != "cliente" {
            permisos = limpiar_permisos(ps);
        }
    }
    if let Some(a) = body.activo {
        if id == user.id {
            return Ok(error_response(400, "No puedes desactivar tu propio usuario."));
        }
        activo = if a { 1 } else { 0 };
    }

    db.prepare("UPDATE usuarios SET nombre = ?, pass_hash = ?, permisos = ?, activo = ?, telefono = ?, ci = ?, carnet_subido = ? WHERE id = ?")
        .bind(&[
            JsValue::from_str(&nombre),
            JsValue::from_str(&hash),
            JsValue::from_str(&serde_json::to_string(&permisos)?),
            JsValue::from_f64(activo as f64),
            js_opt(&telefono),
            JsValue::from_str(&ci),
            JsValue::from_f64(if carnet_nuevo { 1 } else { actual.carnet_subido.unwrap_or(0) } as f64),
            JsValue::from_f64(id as f64),
        ])?
        .run()
        .await?;

    let Some(updated) = usuario_por_id(&db, id).await? else {
        return Ok(error_response(404, "Usuario no encontrado."));
    };
    json_ok(&json!({ "usuario": usuario_json(&updated) }))
}

/// GET /api/admin/users/:id/carnet: foto del carnet que subió el dueño.
async fn admin_carnet(req: Request, ctx: RouteContext<()>) -> Result<Response> {
    let user = match usuario_actual(&req, &ctx.env).await? {
        Ok(u) => u,
        Err(r) => return Ok(r),
    };
    if user.rol != "dueno" {
        return Ok(error_response(403, "Solo el dueño ve los carnets."));
    }
    let Some(id) = parse_id(&ctx, "id") else {
        return Ok(error_response(400, "Usuario inválido."));
    };
    let db = ctx.env.d1("DB")?;
    let Some(u) = usuario_por_id(&db, id).await? else {
        return Ok(error_response(404, "Usuario no encontrado."));
    };
    if u.carnet_subido.unwrap_or(0) == 0 {
        return Ok(error_response(404, "Ese motociclista no tiene carnet subido."));
    }
    let kv = ctx.kv("KV")?;
    let Some(bytes) = kv.get(&format!("carnet:{id}")).bytes().await? else {
        return Ok(error_response(404, "No encontramos la foto del carnet."));
    };
    let b64 = STANDARD.encode(&bytes);
    json_ok(&json!({ "imagen": format!("data:image/jpeg;base64,{b64}") }))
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
    if roles::es_rol_plataforma(&actual.rol) {
        return Ok(error_response(400, "Ese usuario es de la plataforma."));
    }
    db.prepare("DELETE FROM usuarios WHERE id = ?")
        .bind(&[JsValue::from_f64(id as f64)])?
        .run()
        .await?;
    json_ok(&json!({ "ok": true }))
}

// ---------- Admin: productos ----------

async fn guardar_imagen_producto(
    kv: &worker::KvStore,
    id: &str,
    imagen: &str,
) -> std::result::Result<String, String> {
    let t = imagen.trim();
    if t.is_empty() {
        return Ok(String::new());
    }
    if t.starts_with("data:image/") {
        let bytes = decode_data_url(t)?;
        kv.put_bytes(&format!("product_img:{id}"), &bytes)
            .map_err(|_| "No se pudo guardar la imagen.".to_string())?
            .execute()
            .await
            .map_err(|_| "No se pudo guardar la imagen.".to_string())?;
        Ok(format!(
            "/api/productos/{id}/imagen?v={}",
            worker::Date::now().as_millis()
        ))
    } else if t.len() <= 300
        && (t.starts_with("assets/") || t.starts_with("http://") || t.starts_with("https://"))
    {
        Ok(t.to_string())
    } else {
        Err("La imagen del producto no es válida.".to_string())
    }
}

async fn admin_crear_producto(mut req: Request, ctx: RouteContext<()>) -> Result<Response> {
    let user = match usuario_actual(&req, &ctx.env).await? {
        Ok(u) => u,
        Err(r) => return Ok(r),
    };
    if !puede(&user, "productos.gestionar") {
        return Ok(error_response(403, "No tienes permiso para editar el menú."));
    }
    let body: ProductoNuevo = match req.json().await {
        Ok(b) => b,
        Err(_) => return Ok(error_response(400, "Datos del producto inválidos.")),
    };
    let nombre = body.nombre.trim().to_string();
    if nombre.chars().count() < 2 {
        return Ok(error_response(400, "Escribe el nombre del producto."));
    }
    if nombre.chars().count() > 60 {
        return Ok(error_response(400, "El nombre es muy largo (máximo 60 caracteres)."));
    }
    if body.precio < 0 || body.precio > 100000 {
        return Ok(error_response(400, "Escribe un precio válido."));
    }
    let categoria = normalizar_categoria(body.categoria.as_deref().unwrap_or("pizzas"));
    let ingredientes = limpiar_ingredientes(&body.ingredientes);
    let destacado = if body.destacado.unwrap_or(false) { 1 } else { 0 };
    let db = ctx.env.d1("DB")?;
    let mut id = slugify(&nombre);
    if let Some(p) = &body.id {
        let p = slugify(p);
        if !p.is_empty() && p != "producto" && producto_por_id(&db, &p).await?.is_none() {
            id = p;
        }
    }
    if producto_por_id(&db, &id).await?.is_some() {
        let base = id.clone();
        let mut n = 2;
        loop {
            let cand = format!("{base}-{n}");
            if producto_por_id(&db, &cand).await?.is_none() {
                id = cand;
                break;
            }
            n += 1;
            if n > 999 {
                return Ok(error_response(409, "Ya existe un producto con ese nombre."));
            }
        }
    }
    let kv = ctx.kv("KV")?;
    let imagen = match guardar_imagen_producto(&kv, &id, body.imagen.as_deref().unwrap_or("")).await {
        Ok(v) => v,
        Err(m) => return Ok(error_response(400, &m)),
    };
    let orden: Option<i64> = db
        .prepare("SELECT COALESCE(MAX(orden), -1) + 1 AS n FROM productos")
        .first(Some("n"))
        .await?;
    db.prepare("INSERT INTO productos (id, nombre, categoria, ingredientes, precio, imagen, destacado, revisar, orden) VALUES (?, ?, ?, ?, ?, ?, ?, 0, ?)")
        .bind(&[
            JsValue::from_str(&id),
            JsValue::from_str(&nombre),
            JsValue::from_str(&categoria),
            JsValue::from_str(&serde_json::to_string(&ingredientes)?),
            JsValue::from_f64(body.precio as f64),
            JsValue::from_str(&imagen),
            JsValue::from_f64(destacado as f64),
            JsValue::from_f64(orden.unwrap_or(0) as f64),
        ])?
        .run()
        .await?;
    match producto_por_id(&db, &id).await? {
        Some(p) => json_status(201, &json!({ "producto": producto_json(&p) })),
        None => Ok(error_response(500, "No se pudo crear el producto.")),
    }
}

async fn admin_editar_producto(mut req: Request, ctx: RouteContext<()>) -> Result<Response> {
    let user = match usuario_actual(&req, &ctx.env).await? {
        Ok(u) => u,
        Err(r) => return Ok(r),
    };
    if !puede(&user, "productos.gestionar") {
        return Ok(error_response(403, "No tienes permiso para editar el menú."));
    }
    let Some(id) = ctx.param("id").cloned() else {
        return Ok(error_response(400, "Producto inválido."));
    };
    let body: ProductoPatch = match req.json().await {
        Ok(b) => b,
        Err(_) => return Ok(error_response(400, "Datos del producto inválidos.")),
    };
    let db = ctx.env.d1("DB")?;
    let Some(actual) = producto_por_id(&db, &id).await? else {
        return Ok(error_response(404, "Producto no encontrado."));
    };
    let mut nombre = actual.nombre.clone();
    let mut categoria = actual.categoria.clone();
    let mut ingredientes: Vec<String> = serde_json::from_str(&actual.ingredientes).unwrap_or_default();
    let mut precio = actual.precio;
    let mut imagen = actual.imagen.clone();
    let mut destacado = actual.destacado;

    if let Some(n) = &body.nombre {
        let n = n.trim();
        if n.chars().count() < 2 {
            return Ok(error_response(400, "Escribe el nombre del producto."));
        }
        if n.chars().count() > 60 {
            return Ok(error_response(400, "El nombre es muy largo (máximo 60 caracteres)."));
        }
        nombre = n.to_string();
    }
    if let Some(pr) = body.precio {
        if pr < 0 || pr > 100000 {
            return Ok(error_response(400, "Escribe un precio válido."));
        }
        precio = pr;
    }
    if let Some(c) = &body.categoria {
        categoria = normalizar_categoria(c);
    }
    if let Some(ing) = &body.ingredientes {
        ingredientes = limpiar_ingredientes(ing);
    }
    if let Some(d) = body.destacado {
        destacado = if d { 1 } else { 0 };
    }
    if let Some(im) = &body.imagen {
        if !im.trim().is_empty() {
            let kv = ctx.kv("KV")?;
            match guardar_imagen_producto(&kv, &id, im).await {
                Ok(v) => imagen = v,
                Err(m) => return Ok(error_response(400, &m)),
            }
        }
    }

    db.prepare("UPDATE productos SET nombre = ?, categoria = ?, ingredientes = ?, precio = ?, imagen = ?, destacado = ?, actualizado_en = datetime('now') WHERE id = ?")
        .bind(&[
            JsValue::from_str(&nombre),
            JsValue::from_str(&categoria),
            JsValue::from_str(&serde_json::to_string(&ingredientes)?),
            JsValue::from_f64(precio as f64),
            JsValue::from_str(&imagen),
            JsValue::from_f64(destacado as f64),
            JsValue::from_str(&id),
        ])?
        .run()
        .await?;
    match producto_por_id(&db, &id).await? {
        Some(p) => json_ok(&json!({ "producto": producto_json(&p) })),
        None => Ok(error_response(404, "Producto no encontrado.")),
    }
}

async fn admin_borrar_producto(req: Request, ctx: RouteContext<()>) -> Result<Response> {
    let user = match usuario_actual(&req, &ctx.env).await? {
        Ok(u) => u,
        Err(r) => return Ok(r),
    };
    if !puede(&user, "productos.gestionar") {
        return Ok(error_response(403, "No tienes permiso para editar el menú."));
    }
    let Some(id) = ctx.param("id").cloned() else {
        return Ok(error_response(400, "Producto inválido."));
    };
    let db = ctx.env.d1("DB")?;
    let Some(actual) = producto_por_id(&db, &id).await? else {
        return Ok(error_response(404, "Producto no encontrado."));
    };
    db.prepare("DELETE FROM productos WHERE id = ?")
        .bind(&[JsValue::from_str(&id)])?
        .run()
        .await?;
    if actual.imagen.starts_with("/api/productos/") {
        if let Ok(kv) = ctx.kv("KV") {
            let _ = kv.delete(&format!("product_img:{id}")).await;
        }
    }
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
        .get_async("/api/sedes", sedes::listar)
        .get_async("/api/qr", get_qr)
        .get_async("/api/productos/:id/imagen", get_product_image)
        .post_async("/api/orders", crear_pedido)
        .get_async("/api/mis-pedidos", mis_pedidos)
        .get_async("/api/orders/:codigo", ver_pedido_publico)
        .post_async("/api/orders/:codigo/comprobante", subir_comprobante)
        .post_async("/api/auth/login", login)
        .post_async("/api/auth/register", registro)
        .get_async("/api/auth/me", yo)
        .patch_async("/api/auth/me", actualizar_perfil)
        .get_async("/api/admin/orders", admin_pedidos)
        .post_async("/api/admin/venta-rapida", venta_rapida::crear)
        .patch_async("/api/admin/orders/:codigo", admin_patch_pedido)
        .delete_async("/api/admin/orders/:codigo", admin_borrar_pedido)
        .get_async("/api/admin/orders/:codigo/comprobante", admin_comprobante)
        .get_async("/api/admin/motos", admin_motos)
        .get_async("/api/moto/pedidos", moto_pedidos)
        .patch_async("/api/moto/pedidos/:codigo", moto_accion)
        .post_async("/api/reportes", reportes::crear)
        .get_async("/api/reportes/mios", reportes::mios)
        .get_async("/api/root/reportes", reportes::listar)
        .patch_async("/api/root/reportes/:id", reportes::actualizar)
        .get_async("/api/root/resumen", root::resumen)
        .get_async("/api/root/usuarios", root_usuarios::usuarios)
        .get_async("/api/root/fallos", fallos::listar)
        .patch_async("/api/root/usuarios/:id", root_usuarios::cambiar_usuario)
        .get_async("/api/admin/sedes", sedes::admin_listar)
        .post_async("/api/admin/sedes", sedes::crear)
        .put_async("/api/admin/sedes/:id", sedes::actualizar)
        .delete_async("/api/admin/sedes/:id", sedes::borrar)
        .get_async("/api/admin/gestion", gestion::resumen)
        .get_async("/api/admin/egresos", egresos::listar)
        .post_async("/api/admin/egresos", egresos::crear)
        .put_async("/api/admin/egresos/:id", egresos::actualizar)
        .delete_async("/api/admin/egresos/:id", egresos::borrar)
        .get_async("/api/admin/ingresos", ingresos::listar)
        .post_async("/api/admin/ingresos", ingresos::crear)
        .put_async("/api/admin/ingresos/:id", ingresos::actualizar)
        .delete_async("/api/admin/ingresos/:id", ingresos::borrar)
        .get_async("/api/admin/caja", caja::estado)
        .post_async("/api/admin/caja/abrir", caja::abrir)
        .post_async("/api/admin/caja/cerrar", caja::cerrar)
        .post_async("/api/admin/qr", admin_subir_qr)
        .delete_async("/api/admin/qr", admin_borrar_qr)
        .put_async("/api/admin/settings", admin_guardar_ajustes)
        .put_async("/api/admin/negocio", negocio::admin_guardar_negocio)
        .get_async("/api/ubicaciones", ubicaciones::listar)
        .post_async("/api/ubicaciones", ubicaciones::crear)
        .patch_async("/api/ubicaciones/:id", ubicaciones::editar)
        .delete_async("/api/ubicaciones/:id", ubicaciones::borrar)
        .post_async("/api/admin/products", admin_crear_producto)
        .patch_async("/api/admin/products/:id", admin_editar_producto)
        .delete_async("/api/admin/products/:id", admin_borrar_producto)
        .get_async("/api/admin/users", admin_listar_usuarios)
        .get_async("/api/admin/users/:id/carnet", admin_carnet)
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

    let ruta = req.path();
    let metodo = req.method().to_string();
    let env_log = env.clone();
    let mut res = if req.method() == Method::Options {
        Response::empty()?.with_status(204)
    } else {
        match router().run(req, env).await {
            Ok(r) => r,
            Err(e) => {
                console_error!("Error en la API: {e}");
                if let Ok(db) = env_log.d1("DB") {
                    if let Ok(stmt) = db
                        .prepare("INSERT INTO errores (ruta, metodo, mensaje) VALUES (?, ?, ?)")
                        .bind(&[
                            JsValue::from_str(&ruta),
                            JsValue::from_str(&metodo),
                            JsValue::from_str(&e.to_string()),
                        ])
                    {
                        let _ = stmt.run().await;
                    }
                }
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
