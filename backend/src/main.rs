use axum::{
    extract::State,
    http::StatusCode,
    routing::get,
    Json, Router,
};
use serde::{Deserialize, Serialize};
use std::{
    collections::HashMap,
    net::SocketAddr,
    sync::{
        atomic::{AtomicU64, Ordering},
        Arc, RwLock,
    },
};
use tower_http::cors::CorsLayer;

const MENU_EMBEBIDO: &str = include_str!("../../data/menu.json");

#[derive(Clone)]
struct AppState {
    menu: Arc<serde_json::Value>,
    pedidos: Arc<RwLock<Vec<Pedido>>>,
    siguiente_id: Arc<AtomicU64>,
}

#[derive(Clone, Serialize, Deserialize)]
struct Pedido {
    id: u64,
    items: Vec<ItemPedido>,
    total: u32,
    nombre: Option<String>,
    telefono: Option<String>,
    direccion: Option<String>,
    #[serde(default)]
    estado: String,
}

#[derive(Clone, Serialize, Deserialize)]
struct ItemPedido {
    id: String,
    cantidad: u32,
    #[serde(skip_deserializing)]
    nombre: String,
    #[serde(skip_deserializing)]
    precio: u32,
}

#[derive(Deserialize)]
struct PedidoEntrada {
    items: Vec<ItemEntrada>,
    nombre: Option<String>,
    telefono: Option<String>,
    direccion: Option<String>,
}

#[derive(Deserialize)]
struct ItemEntrada {
    id: String,
    cantidad: u32,
}

#[derive(Serialize)]
struct PedidoRespuesta {
    pedido: Pedido,
    whatsapp_url: String,
}

#[derive(Serialize)]
struct ErrorRespuesta {
    error: String,
}

fn cargar_menu() -> serde_json::Value {
    let ruta = std::env::var("MENU_PATH").unwrap_or_else(|_| "../../data/menu.json".into());
    match std::fs::read_to_string(&ruta) {
        Ok(texto) => serde_json::from_str(&texto).unwrap_or_else(|e| {
            eprintln!("Menu invalido en {ruta}: {e}. Uso el menu embebido.");
            serde_json::from_str(MENU_EMBEBIDO).expect("menu embebido valido")
        }),
        Err(_) => serde_json::from_str(MENU_EMBEBIDO).expect("menu embebido valido"),
    }
}

async fn health() -> Json<serde_json::Value> {
    Json(serde_json::json!({ "ok": true, "servicio": "forno-urbano-api" }))
}

async fn menu(State(state): State<AppState>) -> Json<serde_json::Value> {
    Json((*state.menu).clone())
}

async fn crear_pedido(
    State(state): State<AppState>,
    Json(entrada): Json<PedidoEntrada>,
) -> Result<(StatusCode, Json<PedidoRespuesta>), (StatusCode, Json<ErrorRespuesta>)> {
    if entrada.items.is_empty() {
        return Err((
            StatusCode::BAD_REQUEST,
            Json(ErrorRespuesta { error: "El pedido no tiene items.".into() }),
        ));
    }

    let productos = state.menu["productos"]
        .as_array()
        .cloned()
        .unwrap_or_default();
    let catalogo: HashMap<String, (String, u32)> = productos
        .iter()
        .filter_map(|p| {
            Some((
                p["id"].as_str()?.to_string(),
                (
                    p["nombre"].as_str().unwrap_or("").to_string(),
                    p["precio"].as_u64().unwrap_or(0) as u32,
                ),
            ))
        })
        .collect();

    let mut items = Vec::with_capacity(entrada.items.len());
    let mut total: u32 = 0;

    for item in &entrada.items {
        let cantidad = item.cantidad.clamp(1, 50);
        let Some((nombre, precio)) = catalogo.get(&item.id) else {
            return Err((
                StatusCode::BAD_REQUEST,
                Json(ErrorRespuesta { error: format!("Producto desconocido: {}", item.id) }),
            ));
        };
        total += precio * cantidad;
        items.push(ItemPedido {
            id: item.id.clone(),
            cantidad,
            nombre: nombre.clone(),
            precio: *precio,
        });
    }

    let id = state.siguiente_id.fetch_add(1, Ordering::Relaxed);
    let pedido = Pedido {
        id,
        items,
        total,
        nombre: entrada.nombre,
        telefono: entrada.telefono,
        direccion: entrada.direccion,
        estado: "recibido".into(),
    };

    if let Ok(mut lista) = state.pedidos.write() {
        lista.push(pedido.clone());
    }

    let whatsapp = state.menu["negocio"]["whatsapp"]
        .as_str()
        .unwrap_or("59157884267");
    let resumen: Vec<String> = pedido
        .items
        .iter()
        .map(|i| format!("{} x {} ({} Bs)", i.cantidad, i.nombre, i.precio * i.cantidad))
        .collect();
    let texto = format!(
        "¡Hola Forno Urbano! Pedido #{}: {}. Total: {} Bs.",
        pedido.id,
        resumen.join(", "),
        pedido.total
    );
    let whatsapp_url = format!(
        "https://wa.me/{}?text={}",
        whatsapp,
        url_encode(&texto)
    );

    Ok((StatusCode::CREATED, Json(PedidoRespuesta { pedido, whatsapp_url })))
}

async fn listar_pedidos(State(state): State<AppState>) -> Json<Vec<Pedido>> {
    let lista = state.pedidos.read().map(|l| l.clone()).unwrap_or_default();
    Json(lista)
}

fn url_encode(texto: &str) -> String {
    let mut salida = String::new();
    for b in texto.bytes() {
        match b {
            b'A'..=b'Z' | b'a'..=b'z' | b'0'..=b'9' | b'-' | b'_' | b'.' | b'~' => {
                salida.push(b as char)
            }
            b' ' => salida.push_str("%20"),
            _ => salida.push_str(&format!("%{:02X}", b)),
        }
    }
    salida
}

#[tokio::main]
async fn main() {
    let state = AppState {
        menu: Arc::new(cargar_menu()),
        pedidos: Arc::new(RwLock::new(Vec::new())),
        siguiente_id: Arc::new(AtomicU64::new(1)),
    };

    let app = Router::new()
        .route("/api/health", get(health))
        .route("/api/menu", get(menu))
        .route("/api/orders", get(listar_pedidos).post(crear_pedido))
        .layer(CorsLayer::permissive())
        .with_state(state);

    let puerto: u16 = std::env::var("PORT")
        .ok()
        .and_then(|p| p.parse().ok())
        .unwrap_or(8080);
    let addr = SocketAddr::from(([0, 0, 0, 0], puerto));
    let listener = tokio::net::TcpListener::bind(addr)
        .await
        .expect("no se pudo iniciar el servidor");
    println!("Forno Urbano API en http://{addr}");
    axum::serve(listener, app).await.expect("error del servidor");
}
