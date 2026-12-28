//! Reglas de la Fase 6: egresos por grupo, caja y fechas locales de Bolivia.

use serde::Deserialize;

/// Grupos de egresos que el dueño puede elegir.
pub const GRUPOS: [&str; 5] = ["insumos", "personal", "servicios", "delivery", "otros"];

#[derive(Deserialize)]
pub struct EgresoEntrada {
    pub grupo: String,
    pub descripcion: String,
    pub monto: i64,
    #[serde(default)]
    pub fecha: String,
}

#[derive(Deserialize)]
pub struct AbrirEntrada {
    #[serde(default)]
    pub monto_inicial: Option<i64>,
}

#[derive(Deserialize)]
pub struct CerrarEntrada {
    #[serde(default)]
    pub monto_contado: Option<i64>,
    #[serde(default)]
    pub nota: String,
}

/// Grupo de egreso permitido (en minúsculas) o None si no existe.
pub fn grupo_valido(grupo: &str) -> Option<&'static str> {
    let g = grupo.trim().to_lowercase();
    GRUPOS.iter().copied().find(|x| *x == g)
}

/// Comprueba una fecha "AAAA-MM-DD" entre 2000 y 2100.
pub fn fecha_valida(s: &str) -> bool {
    let p: Vec<&str> = s.split('-').collect();
    if p.len() != 3 || p[0].len() != 4 || p[1].len() != 2 || p[2].len() != 2 {
        return false;
    }
    let (Ok(a), Ok(m), Ok(d)) = (
        p[0].parse::<i64>(),
        p[1].parse::<i64>(),
        p[2].parse::<i64>(),
    ) else {
        return false;
    };
    if !(2000..=2100).contains(&a) || !(1..=12).contains(&m) || d < 1 {
        return false;
    }
    let dias = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
    let bisiesto = (a % 4 == 0 && a % 100 != 0) || a % 400 == 0;
    let tope = if m == 2 && bisiesto { 29 } else { dias[(m - 1) as usize] };
    d <= tope
}

/// Valida el egreso y devuelve (grupo, descripción, fecha) limpios.
pub fn validar_egreso(e: &EgresoEntrada) -> Result<(String, String, String), &'static str> {
    let grupo = grupo_valido(&e.grupo).ok_or("Elige un grupo válido para el egreso.")?;
    let descripcion: String = e.descripcion.trim().chars().take(120).collect();
    if descripcion.chars().count() < 2 {
        return Err("Escribe en qué gastaste.");
    }
    if !(1..=1_000_000).contains(&e.monto) {
        return Err("El monto debe estar entre 1 y 1 000 000.");
    }
    if !fecha_valida(&e.fecha) {
        return Err("Elige una fecha válida.");
    }
    Ok((grupo.to_string(), descripcion, e.fecha.clone()))
}

pub fn validar_monto_inicial(v: i64) -> Result<i64, &'static str> {
    if !(0..=100_000).contains(&v) {
        return Err("El monto inicial debe estar entre 0 y 100 000.");
    }
    Ok(v)
}

pub fn validar_cierre(contado: Option<i64>, nota: &str) -> Result<(i64, String), &'static str> {
    let contado = contado.ok_or("Escribe cuánto efectivo contaste.")?;
    if !(0..=1_000_000).contains(&contado) {
        return Err("El efectivo contado debe estar entre 0 y 1 000 000.");
    }
    let nota: String = nota.trim().chars().take(200).collect();
    Ok((contado, nota))
}

/// Minutos desde la época para una fecha UTC "AAAA-MM-DD HH:MM:SS".
fn a_minutos(s: &str) -> Option<i64> {
    let (f, h) = s.split_once(' ')?;
    let p: Vec<&str> = f.split('-').collect();
    let q: Vec<&str> = h.split(':').collect();
    if p.len() != 3 || q.len() < 2 {
        return None;
    }
    let (a, m, d) = (p[0].parse::<i64>().ok()?, p[1].parse::<i64>().ok()?, p[2].parse::<i64>().ok()?);
    let (hh, mm) = (q[0].parse::<i64>().ok()?, q[1].parse::<i64>().ok()?);
    let a2 = if m <= 2 { a - 1 } else { a };
    let era = if a2 >= 0 { a2 } else { a2 - 399 } / 400;
    let yoe = a2 - era * 400;
    let mp = if m > 2 { m - 3 } else { m + 9 };
    let doy = (153 * mp + 2) / 5 + d - 1;
    let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy;
    Some((era * 146097 + doe - 719468) * 1440 + hh * 60 + mm)
}

/// Minutos entre dos fechas UTC "AAAA-MM-DD HH:MM:SS".
pub fn minutos_entre(desde: &str, hasta: &str) -> Option<i64> {
    Some(a_minutos(hasta)? - a_minutos(desde)?)
}

/// Fecha local de Bolivia (UTC-4) de un pedido guardado en UTC.
pub fn fecha_local(utc: &str) -> String {
    let Some(min) = a_minutos(utc) else {
        return utc.chars().take(10).collect();
    };
    let z = (min - 240).div_euclid(1440) + 719468;
    let era = if z >= 0 { z } else { z - 146096 } / 146097;
    let doe = z - era * 146097;
    let yoe = (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365;
    let a = yoe + era * 400;
    let doy = doe - (365 * yoe + yoe / 4 - yoe / 100);
    let mp = (5 * doy + 2) / 153;
    let d = doy - (153 * mp + 2) / 5 + 1;
    let m = if mp < 10 { mp + 3 } else { mp - 9 };
    let a = if m <= 2 { a + 1 } else { a };
    format!("{a:04}-{m:02}-{d:02}")
}

#[derive(serde::Deserialize)]
pub struct IngresoEntrada {
    pub descripcion: String,
    pub monto: i64,
    #[serde(default)]
    pub fecha: String,
}

/// Valida el ingreso y devuelve (descripción, fecha) limpios.
pub fn validar_ingreso(e: &IngresoEntrada) -> Result<(String, String), &'static str> {
    let descripcion: String = e.descripcion.trim().chars().take(120).collect();
    if descripcion.chars().count() < 2 {
        return Err("Escribe en qué fue el ingreso.");
    }
    if !(1..=1_000_000).contains(&e.monto) {
        return Err("El monto debe estar entre 1 y 1 000 000.");
    }
    if !fecha_valida(&e.fecha) {
        return Err("Elige una fecha válida.");
    }
    Ok((descripcion, e.fecha.clone()))
}
