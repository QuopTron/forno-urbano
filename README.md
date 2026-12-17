# Forno Urbano · Pizzas Artesanales

App **Flutter** (una sola app para web, Android, iOS, Windows, macOS y Linux) + API en **Rust** sobre Cloudflare Workers, D1 y KV. Todo en planes gratuitos.

- Web (PWA): https://fornourbano.pages.dev
- API: https://forno-urbano-api.guttural-engineer.workers.dev
- Repo: https://github.com/QuopTron/forno-urbano

## Qué hace

- Menú con 7 pizzas familiares (40 cm) y slice a Bs 10, con fotos.
- Pedido con dos formas: **delivery por motito** (pide dirección) o **recojo en el local**.
- Pago **solo con QR**: el cliente escanea el QR y sube la foto de su comprobante.
- El dueño (o un empleado con permiso `pagos.confirmar`) acepta o rechaza el comprobante.
- Seguimiento del pedido por código, con estados: esperando pago, pago en revisión, confirmado, en preparación, en camino / listo para recojo, entregado, cancelado.
- Panel del local: pedidos (con filtros y auto-actualización), QR y nota de pago, y usuarios.
- El dueño crea usuarios y les da acciones: `pedidos.ver`, `pedidos.gestionar`, `pagos.confirmar`, `qr.gestionar`.
- Sin emojis: todos los iconos son de Material con colores de la marca.

## Estructura

```
data/menu.json            Fuente de verdad del menú (el backend lo embebe al compilar)
app/                      App Flutter (código en app/lib)
  lib/main.dart           Inicio y tema
  lib/home_page.dart      Pantalla principal (hero, promo, menú, cómo pedir, pie)
  lib/order_dialogs.dart  Modales: carrito/checkout, pago QR + comprobante, seguimiento, cómo pedir
  lib/admin_dialogs.dart  Modales: login, panel (pedidos, QR, usuarios), comprobante, usuario
  lib/api.dart            Cliente HTTP del Worker
  lib/app_state.dart      Estado (carrito, sesión, pedido activo) con shared_preferences
  lib/models.dart         Modelos y etiquetas de estados
  lib/theme.dart          Colores, tema e iconos de marca
  lib/utils.dart          Comprimir imagen, WhatsApp, mapa, formatos
  lib/widgets.dart        Ventana modal adaptable y componentes
  assets/pizzas/          Fotos de pizzas (se empaquetan en la app)
  web/                    index.html, manifest e iconos PWA
  android/ ios/ windows/ macos/ linux/   Proyectos de cada plataforma
backend/                  Worker en Rust (worker-rs 0.9)
  src/lib.rs              Rutas de la API
  src/auth.rs             JWT HS256 y hash de contraseñas
  migrations/0001_init.sql  Tablas D1 (pedidos, usuarios, ajustes)
  wrangler.toml           Bindings: DB (D1), KV, JWT_SECRET, ADMIN_PASSWORD
web/                      Build web de Flutter (lo que se publica en Cloudflare Pages)
scripts/
  smoke-test.mjs          Prueba de humo contra la API desplegada (29 checks)
  make-icons.py           Genera iconos PWA, Android y Windows
  sync-data.mjs           Valida data/menu.json
```

## Cambiar precios o pizzas

1. Edita `data/menu.json`.
2. Valida con `node scripts/sync-data.mjs`.
3. Reconstruye y despliega el Worker (el menú va embebido):

```bash
cd backend
worker-build --release
npx wrangler deploy
```

4. La app (web, móvil y PC) toma el menú de la API; no hay que recompilar la app.

## Comandos de la app Flutter

```bash
cd app
flutter pub get

# Web (producción)
flutter build web --release
# copiar app/build/web/* a web/ y publicar
cd ..
npx wrangler pages deploy web --project-name=fornourbano --branch=main --commit-dirty=true

# Windows (PC)
cd app
flutter build windows --release
# resultado: app/build/windows/x64/runner/Release/forno_urbano.exe (y sus DLL)

# Android (APK)
flutter doctor --android-licenses   # una sola vez
flutter build apk --release
# resultado: app/build/app/outputs/flutter-apk/app-release.apk

# iOS / macOS / Linux: mismo código, se compila en Mac o Linux (o con GitHub Actions)
```

Binarios ya generados en `dist/` (no se suben al repo): `dist/forno-urbano-android.apk` y `dist/forno-urbano-windows.zip` (descomprimir y ejecutar `forno_urbano.exe`).

La URL de la API está en `app/lib/api.dart` (`kApiBase`). Se puede cambiar sin tocar código con `--dart-define=API_BASE=https://...`.

## API (Worker Rust)

Todas las rutas bajo `/api`. Respuestas JSON; imágenes (QR y comprobantes) se guardan como bytes en KV.

| Método | Ruta | Uso |
|---|---|---|
| GET | `/api/health` | Estado del servicio |
| GET | `/api/menu` | Menú y datos del negocio |
| GET | `/api/config` | `qr_disponible` y `pago_nota` (solo D1, no toca KV) |
| GET | `/api/qr` | Imagen del QR de pago |
| POST | `/api/orders` | Crear pedido |
| GET | `/api/orders/:codigo` | Ver pedido (público) |
| POST | `/api/orders/:codigo/comprobante` | Subir comprobante (data URL base64) |
| POST | `/api/auth/login` | Login del dueño/empleado |
| GET | `/api/auth/me` | Usuario y acciones |
| GET | `/api/admin/orders` | Listar pedidos |
| PATCH | `/api/admin/orders/:codigo` | Cambiar `estado` o `pago_estado` |
| GET | `/api/admin/orders/:codigo/comprobante` | Ver comprobante (requiere sesión) |
| POST | `/api/admin/qr` | Subir/cambiar QR (`qr.gestionar`) |
| PUT | `/api/admin/settings` | Guardar nota de pago (`qr.gestionar`) |
| GET/POST | `/api/admin/users` | Listar/crear usuarios (solo dueño) |
| PATCH/DELETE | `/api/admin/users/:id` | Editar (permisos, clave, activo) / borrar (solo dueño) |

### Backend en local o despliegue

```bash
cd backend
worker-build --release
npx wrangler deploy

# migración inicial de D1 (ya aplicada)
npx wrangler d1 execute fornourbano --remote --file=migrations/0001_init.sql

# prueba de humo contra la API desplegada
node --dns-result-order=ipv4first scripts/smoke-test.mjs
```

Bindings en `backend/wrangler.toml`:
- `DB`: D1 `fornourbano`
- `KV`: namespace `FORNO_KV` (QR y comprobantes)
- `JWT_SECRET` y `ADMIN_PASSWORD` (variables en `wrangler.toml`; cámbialos con `npx wrangler secret put JWT_SECRET` / `ADMIN_PASSWORD` si quieres guardarlos cifrados)

## Acceso del local

- Usuario: `admin` · Contraseña: `forno2026` (cámbiala cuanto antes con `npx wrangler secret put ADMIN_PASSWORD` y vuelve a desplegar; el dueño se crea la primera vez que se llama a `/api/health` o al login).
- En la app: botón de candado arriba a la derecha o "Panel del local" en el pie.
- Primero sube el **QR de pago real** en la pestaña "QR y pago". Hoy no hay QR cargado: los clientes ven el aviso y pueden pedirlo por WhatsApp o pagar en el local.

## Plan gratis de Cloudflare (uso actual)

- **Pages**: hosting del build web de Flutter (ilimitado en estáticos).
- **Workers**: 100 000 peticiones/día. La app hace ~2 al abrir (menú + config).
- **D1**: 5 millones de lecturas/día y 100 000 escrituras/día.
- **KV**: 100 000 lecturas/día y 1 000 escrituras/día. Solo se lee al mostrar el QR o un comprobante; `/api/config` ya no lee KV (usa la tabla `ajustes` de D1).
- El panel se actualiza cada 12 s y el seguimiento cada 8 s mientras la ventana está abierta.

## Pendientes

- Subir el QR de pago real desde el panel.
- Confirmar precios de Atrevida de Pepperoni y Deliciosa con Tocino (75 u 80 Bs; hoy figuran en 75).
- Confirmar si Hawaiana y Margarita siguen en el menú.
- Reemplazar las fotos generadas por fotos reales del negocio.
- Cambiar la contraseña del dueño (`ADMIN_PASSWORD`).
- Publicar el APK de Android / instalador de Windows (los binarios se generan con los comandos de arriba; no se suben al repo).
