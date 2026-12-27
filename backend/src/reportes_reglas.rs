//! Reglas de la Fase 7: reportes de errores que envían los usuarios a root.

use serde::Deserialize;

/// Estados por los que pasa un reporte de error.
pub const ESTADOS_REPORTE: [&str; 3] = ["nuevo", "revisando", "resuelto"];

#[derive(Deserialize)]
pub struct ReporteEntrada {
    pub mensaje: String,
    #[serde(default)]
    pub pantalla: String,
    #[serde(default)]
    pub version: String,
}

#[derive(Deserialize)]
pub struct ReporteCambio {
    pub estado: String,
    #[serde(default)]
    pub nota: String,
}

/// Valida y limpia lo que envía el usuario: (mensaje, pantalla, versión).
pub fn validar_reporte(e: &ReporteEntrada) -> Result<(String, String, String), &'static str> {
    let mensaje: String = e.mensaje.trim().chars().take(1000).collect();
    if mensaje.chars().count() < 5 {
        return Err("Cuenta qué pasó con un poco más de detalle (mínimo 5 letras).");
    }
    let pantalla: String = e.pantalla.trim().chars().take(60).collect();
    let version: String = e.version.trim().chars().take(20).collect();
    Ok((mensaje, pantalla, version))
}

/// Estado de reporte permitido (en minúsculas) o None si no existe.
pub fn estado_valido(estado: &str) -> Option<&'static str> {
    let e = estado.trim().to_lowercase();
    ESTADOS_REPORTE.iter().copied().find(|x| *x == e)
}
