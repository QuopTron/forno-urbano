//! Reglas para armar las líneas de un pedido: porciones (6 a 8 por defecto,
//! nunca menos de 6) y aditamentos que el dueño dejó activos. Valida cada
//! línea, agrupa las iguales y calcula el precio con los extras.

use std::collections::HashMap;

use serde_json::Value;

use crate::{ItemEntrada, ProductoRow};

/// Reglas vigentes del negocio: rango de porciones y aditamentos activos.
pub struct ReglasPedido {
    minimo: i64,
    maximo: i64,
    activos: HashMap<String, (String, i64)>, // id -> (nombre, precio)
}

/// Línea lista para guardar: precio unitario con extras y subtotal.
pub struct LineaPedido {
    pub id: String,
    pub nombre: String,
    pub precio: i64,
    pub cantidad: i64,
    pub subtotal: i64,
    pub porciones: Option<i64>,
    pub aditamentos: Vec<String>, // nombres para mostrar
    pub imagen: String,
    ids_aditamentos: Vec<String>, // ids para agrupar líneas iguales
}

impl ReglasPedido {
    /// Lee las reglas del negocio; usa 6 y 8 porciones si faltan datos.
    pub fn desde_negocio(negocio: &Value) -> Self {
        let minimo = negocio["porciones_min"].as_i64().unwrap_or(6).clamp(6, 12);
        let maximo = negocio["porciones_max"]
            .as_i64()
            .unwrap_or(8)
            .clamp(minimo, 12);
        // Si no hay lista guardada, todos los del catálogo están activos.
        let guardados = negocio["aditamentos_activos"].as_array();
        let activos_ids: Vec<String> = guardados
            .map(|lista| {
                lista
                    .iter()
                    .filter_map(|x| x.as_str().map(str::to_string))
                    .collect()
            })
            .unwrap_or_default();
        let mut activos = HashMap::new();
        for a in negocio["aditamentos_catalogo"]
            .as_array()
            .into_iter()
            .flatten()
        {
            let Some(id) = a["id"].as_str() else { continue };
            if guardados.is_some() && !activos_ids.iter().any(|x| x == id) {
                continue;
            }
            let nombre = a["nombre"].as_str().unwrap_or(id).to_string();
            let precio = a["precio"].as_i64().unwrap_or(0).max(0);
            activos.insert(id.to_string(), (nombre, precio));
        }
        Self { minimo, maximo, activos }
    }
}

/// Valida y agrupa los ítems del pedido; devuelve un error legible si falla.
pub fn normalizar(
    items: &[ItemEntrada],
    productos: &[ProductoRow],
    reglas: &ReglasPedido,
) -> Result<Vec<LineaPedido>, String> {
    let mut salida: Vec<LineaPedido> = Vec::new();
    for it in items {
        let Some(p) = productos.iter().find(|p| p.id == it.id) else {
            return Err("Hay un producto que no existe en el menú.".into());
        };
        let cantidad = it.cantidad.clamp(1, 50);
        // 1) Aditamentos: sin repetir y solo los que el dueño tiene activos.
        let mut ids: Vec<String> = Vec::new();
        for a in it.aditamentos.iter().flatten() {
            let a = a.trim().to_lowercase();
            if !reglas.activos.contains_key(&a) {
                return Err("Ese aditamento no está disponible.".into());
            }
            if !ids.contains(&a) {
                ids.push(a);
            }
        }
        ids.sort();
        // 2) Porciones: solo pizzas; los slices no se cortan.
        let porciones = match (p.categoria.as_str(), it.porciones) {
            ("slice", _) | (_, None) | (_, Some(0)) => None,
            (_, Some(n)) if n >= reglas.minimo && n <= reglas.maximo => Some(n),
            _ => {
                return Err(format!(
                    "Elige entre {} y {} porciones.",
                    reglas.minimo, reglas.maximo
                ))
            }
        };
        // 3) Precio unitario = precio de la pizza + aditamentos elegidos.
        let extra: i64 = ids
            .iter()
            .filter_map(|a| reglas.activos.get(a).map(|(_, precio)| *precio))
            .sum();
        let precio = p.precio + extra;
        // 4) Si ya existe una línea igual, solo se suma la cantidad.
        if let Some(l) = salida
            .iter_mut()
            .find(|l| l.id == p.id && l.porciones == porciones && l.ids_aditamentos == ids)
        {
            l.cantidad = (l.cantidad + cantidad).min(50);
            l.subtotal = l.precio * l.cantidad;
            continue;
        }
        let nombres = ids
            .iter()
            .filter_map(|a| reglas.activos.get(a).map(|(nombre, _)| nombre.clone()))
            .collect();
        salida.push(LineaPedido {
            id: p.id.clone(),
            nombre: p.nombre.clone(),
            precio,
            cantidad,
            subtotal: precio * cantidad,
            porciones,
            aditamentos: nombres,
            imagen: p.imagen.clone(),
            ids_aditamentos: ids,
        });
    }
    Ok(salida)
}
