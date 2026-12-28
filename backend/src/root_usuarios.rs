//! Rutas /api/root/usuarios: root lista las cuentas de la plataforma
//! y puede activarlas o desactivarlas. No toca la cuenta root ni la
//! del dueño: el negocio no es parte de la plataforma.

use serde::Deserialize;
use serde_json::{json, Value};
use wasm_bindgen::JsValue;
use worker::*;

use crate::{error_response, json_ok, parse_id, solo_root};

const CAMPOS: &str = "id, nombre, usuario, rol, activo, creado_en, telefono, email";

#[derive(Deserialize)]
pub struct UsuarioCambio {
    pub activo: bool,
}

#[derive(Deserialize)]
struct UsuarioFila {
    id: i64,
    nombre: String,
    usuario: String,
    rol: String,
    activo: i64,
    creado_en: String,
    telefono: Option<String>,
    email: Option<String>,
}

fn usuario_json(u: &UsuarioFila) -> Value {
    json!({
        "id": u.id,
        "nombre": u.nombre,
        "usuario": u.usuario,
        "rol": u.rol,
        "es_root": u.rol == "root",
        "activo": u.activo != 0,
        "creado_en": u.creado_en,
        "telefono": u.telefono,
        "email": u.email
    })
}

async fn usuario_por_id(db: &D1Database, id: i64) -> Result<Option<UsuarioFila>> {
    db.prepare(&format!("SELECT {CAMPOS} FROM usuarios WHERE id = ?"))
        .bind(&[JsValue::from_f64(id as f64)])?
        .first(None)
        .await
}

/// GET /api/root/usuarios: todas las cuentas de la plataforma (sin contraseñas).
pub async fn usuarios(req: Request, ctx: RouteContext<()>) -> Result<Response> {
    if let Err(r) = solo_root(&req, &ctx.env).await? {
        return Ok(r);
    }
    let db = ctx.env.d1("DB")?;
    let res = db
        .prepare(&format!("SELECT {CAMPOS} FROM usuarios ORDER BY id ASC LIMIT 500"))
        .all()
        .await?;
    let filas: Vec<UsuarioFila> = res.results()?;
    let lista: Vec<Value> = filas.iter().map(usuario_json).collect();
    json_ok(&json!({ "usuarios": lista }))
}

/// PATCH /api/root/usuarios/:id: root activa o desactiva una cuenta del negocio.
pub async fn cambiar_usuario(mut req: Request, ctx: RouteContext<()>) -> Result<Response> {
    let yo = match solo_root(&req, &ctx.env).await? {
        Ok(u) => u,
        Err(r) => return Ok(r),
    };
    let Some(id) = parse_id(&ctx, "id") else {
        return Ok(error_response(400, "Usuario inválido."));
    };
    let body: UsuarioCambio = match req.json().await {
        Ok(b) => b,
        Err(_) => return Ok(error_response(400, "Datos inválidos.")),
    };
    let db = ctx.env.d1("DB")?;
    let Some(usuario) = usuario_por_id(&db, id).await? else {
        return Ok(error_response(404, "Usuario no encontrado."));
    };
    if usuario.rol == "root" || usuario.id == yo.id {
        return Ok(error_response(400, "No puedes cambiar la cuenta root."));
    }
    if usuario.rol == "dueno" {
        return Ok(error_response(400, "No puedes cambiar la cuenta del dueño."));
    }
    let activo = if body.activo { 1 } else { 0 };
    db.prepare("UPDATE usuarios SET activo = ? WHERE id = ?")
        .bind(&[
            JsValue::from_f64(activo as f64),
            JsValue::from_f64(id as f64),
        ])?
        .run()
        .await?;
    match usuario_por_id(&db, id).await? {
        Some(u) => json_ok(&json!({ "usuario": usuario_json(&u) })),
        None => Ok(error_response(500, "No se pudo actualizar el usuario.")),
    }
}
