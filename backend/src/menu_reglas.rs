//! Reglas del menú que define el dueño: rango de porciones para cortar una
//! pizza (mínimo 6, por defecto 6 a 8) y qué aditamentos puede elegir el
//! cliente. Se validan antes de guardar en `PUT /api/admin/negocio`.

use serde_json::{json, Map, Value};

/// Ids de aditamentos disponibles en el catálogo embebido de `data/menu.json`.
fn catalogo() -> Vec<String> {
    crate::menu_value()["negocio"]["aditamentos_catalogo"]
        .as_array()
        .map(|lista| {
            lista
                .iter()
                .filter_map(|a| a["id"].as_str().map(str::to_string))
                .collect()
        })
        .unwrap_or_default()
}

/// Copia al mapa de cambios las reglas válidas que llegan en la entrada.
/// Devuelve `Err` con un mensaje claro si algún valor no sirve.
pub fn aplicar_reglas(
    entrada: &Map<String, Value>,
    cambios: &mut Map<String, Value>,
) -> Result<(), &'static str> {
    // 1) Porciones: enteros entre 6 y 12; nunca se permite un mínimo menor a 6.
    let minimo = entrada.get("porciones_min").and_then(Value::as_i64);
    let maximo = entrada.get("porciones_max").and_then(Value::as_i64);
    if let Some(n) = minimo {
        if !(6..=12).contains(&n) {
            return Err("El mínimo de porciones debe estar entre 6 y 12.");
        }
    }
    if let Some(n) = maximo {
        if !(6..=12).contains(&n) {
            return Err("El máximo de porciones debe estar entre 6 y 12.");
        }
    }
    if let (Some(a), Some(b)) = (minimo, maximo) {
        if a > b {
            return Err("El mínimo de porciones no puede ser mayor que el máximo.");
        }
    }
    if let Some(n) = minimo {
        cambios.insert("porciones_min".into(), Value::from(n));
    }
    if let Some(n) = maximo {
        cambios.insert("porciones_max".into(), Value::from(n));
    }
    // 2) Aditamentos activos: solo ids que existan en el catálogo, sin repetir.
    if let Some(activos) = entrada.get("aditamentos_activos") {
        let Some(lista) = activos.as_array() else {
            return Err("La lista de aditamentos no es válida.");
        };
        let validos = catalogo();
        let mut elegidos: Vec<String> = Vec::new();
        for valor in lista {
            let Some(id) = valor.as_str() else {
                return Err("La lista de aditamentos no es válida.");
            };
            if !validos.iter().any(|v| v == id) {
                return Err("Hay un aditamento que no existe en el catálogo.");
            }
            if !elegidos.iter().any(|e| e == id) {
                elegidos.push(id.to_string());
            }
        }
        cambios.insert("aditamentos_activos".into(), json!(elegidos));
    }
    Ok(())
}
