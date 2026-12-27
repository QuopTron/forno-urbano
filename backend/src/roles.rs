//! Reglas de los 4 roles del negocio y del rol root de la plataforma.
//! Roles del negocio: cliente, dueño (`dueno`), empleado y motociclista.
//! Root es de plataforma: soporte, reportes de errores y caja.

use wasm_bindgen::JsValue;
use worker::*;

use crate::auth::hash_password;
use crate::env_var;

/// Traduce el rol que pide el dueño a un rol que puede crear.
/// Devuelve `None` si no existe o si es de plataforma (root, dueno).
pub fn rol_creable(rol: Option<&str>) -> Option<&'static str> {
    match rol {
        Some("cliente") => Some("cliente"),
        Some("motociclista") => Some("motociclista"),
        Some("empleado") | None => Some("empleado"),
        _ => None,
    }
}

/// Los roles de plataforma no los lista ni los modifica el dueño.
pub fn es_rol_plataforma(rol: &str) -> bool {
    rol == "root"
}

/// Crea el usuario root si falta y si existe la variable ROOT_PASSWORD.
/// Si la variable no está cargada, no hace nada (root se activa después).
pub async fn asegurar_root(env: &Env) -> Result<()> {
    let pass = env_var(env, "ROOT_PASSWORD", "");
    if pass.trim().is_empty() {
        return Ok(());
    }
    let db = env.d1("DB")?;
    let existe: Option<i64> = db
        .prepare("SELECT id FROM usuarios WHERE rol = 'root' LIMIT 1")
        .first(Some("id"))
        .await?;
    if existe.is_some() {
        return Ok(());
    }
    let hash = hash_password("root", &pass);
    db.prepare(
        "INSERT INTO usuarios (nombre, usuario, pass_hash, rol, permisos, activo) \
         VALUES (?, ?, ?, 'root', '[]', 1)",
    )
    .bind(&[
        JsValue::from_str("Root"),
        JsValue::from_str("root"),
        JsValue::from_str(&hash),
    ])?
    .run()
    .await?;
    Ok(())
}
