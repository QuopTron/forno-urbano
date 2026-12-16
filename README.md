# Forno Urbano · Pizzas Artesanales

App web (PWA) y API para la pizzería **Forno Urbano**.
Sitio: https://fornourbano.pages.dev

## Estructura

```
data/menu.json        Fuente de verdad del menú (negocio, promos, productos)
web/                  App web (PWA) que se publica en Cloudflare Pages
  index.html          Página principal
  styles.css          Diseño
  app.js              Lógica: lee el menú, arma el pedido por WhatsApp
  sw.js               Service worker (funciona sin conexión)
  manifest.webmanifest
  data/menu.json      Copia del menú (la genera scripts/sync-data.mjs)
  assets/             Logo y fotos de pizzas
backend/              API en Rust (Axum) para pedidos
  src/main.rs
scripts/sync-data.mjs Copia data/menu.json a web/data/menu.json
docs/                 Análisis de las imágenes y del negocio
```

## Cambiar precios o pizzas

1. Edita `data/menu.json`.
2. Ejecuta `node scripts/sync-data.mjs` (copia el menú a `web/data/menu.json`).
3. Haz commit y push. Cloudflare Pages publica solo.

## App web en local

```bash
node scripts/sync-data.mjs
npx serve web
```

Abre la URL que muestra `serve`.

## Backend en Rust

```bash
cd backend
cargo run
```

Rutas:
- `GET /api/health`
- `GET /api/menu`
- `POST /api/orders` con `{ "items": [{ "id": "coqueta", "cantidad": 1 }], "nombre": "...", "telefono": "...", "direccion": "..." }`
- `GET /api/orders`

Variables: `PORT` (por defecto 8080), `MENU_PATH` (por defecto `../../data/menu.json`).

El menú va embebido en el binario. Si `MENU_PATH` existe, lo lee al arrancar.
Los pedidos se guardan en memoria: es un esqueleto. El siguiente paso es pasarlos a SQLite con `sqlx`.

## Publicar en Cloudflare Pages

```bash
npx wrangler pages deploy web --project-name=fornourbano
```

## Pendientes

- Confirmar precios: Atrevida de Pepperoni y Deliciosa con Tocino (80 o 75 Bs).
- Confirmar si Hawaiana y Margarita siguen en el menú.
- Reemplazar las fotos generadas por las fotos reales del negocio.
- Conectar el backend Rust a SQLite y a un hosting cuando haya pedidos en la app.
- Nota: las imágenes originales del chat aún no están en el repo.
