//! GET /api/root/resumen: conteos de la plataforma para root
//! (usuarios por rol y reportes por estado). Sin datos del negocio:
//! ni pedidos, ni ventas, ni el nombre del local.

use serde::Deserialize;
use serde_json::json;
use worker::*;

use crate::{json_ok, solo_root};

#[derive(Deserialize)]
struct Conteo {
    clave: String,
    n: i64,
}

/// Cuenta por clave en una tabla: devuelve pares (clave, cantidad).
async fn conteo_por_clave(db: &D1Database, sql: &str) -> Result<Vec<(String, i64)>> {
    let res = db.prepare(sql).all().await?;
    let filas: Vec<Conteo> = res.results()?;
    Ok(filas.into_iter().map(|c| (c.clave, c.n)).collect())
}

fn buscar(mapa: &[(String, i64)], clave: &str) -> i64 {
    mapa.iter().find(|(k, _)| k == clave).map(|(_, n)| *n).unwrap_or(0)
}

/// GET /api/root/resumen: administración de la plataforma en números.
pub async fn resumen(req: Request, ctx: RouteContext<()>) -> Result<Response> {
    if let Err(r) = solo_root(&req, &ctx.env).await? {
        return Ok(r);
    }
    let db = ctx.env.d1("DB")?;
    let por_rol = conteo_por_clave(
        &db,
        "SELECT rol AS clave, COUNT(*) AS n FROM usuarios GROUP BY rol",
    )
    .await?;
    let por_estado = conteo_por_clave(
        &db,
        "SELECT estado AS clave, COUNT(*) AS n FROM reportes_errores GROUP BY estado",
    )
    .await?;
    let total_usuarios: i64 = por_rol.iter().map(|(_, n)| *n).sum();
    let total_reportes: i64 = por_estado.iter().map(|(_, n)| *n).sum();

    json_ok(&json!({
        "usuarios": {
            "total": total_usuarios,
            "cliente": buscar(&por_rol, "cliente"),
            "dueno": buscar(&por_rol, "dueno"),
            "empleado": buscar(&por_rol, "empleado"),
            "motociclista": buscar(&por_rol, "motociclista"),
            "root": buscar(&por_rol, "root")
        },
        "reportes": {
            "total": total_reportes,
            "nuevo": buscar(&por_estado, "nuevo"),
            "revisando": buscar(&por_estado, "revisando"),
            "resuelto": buscar(&por_estado, "resuelto")
        }
    }))
}
