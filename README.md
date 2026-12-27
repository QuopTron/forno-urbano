# Forno Urbano · Pizzas Artesanales

App **Flutter** (una sola app para web, Android, iOS, Windows, macOS y Linux) + API en **Rust** sobre Cloudflare Workers, D1 y KV. Todo en planes gratuitos.

- Web (PWA): https://fornourbano.pages.dev
- API: https://forno-urbano-api.guttural-engineer.workers.dev
- Repo: https://github.com/QuopTron/forno-urbano

## Qué hace

- Menú con 5 pizzas familiares (40 cm) y slice a Bs 10, con fotos: Coqueta de Jamón (70), Atrevida de Pepperoni (80), Deliciosa con Tocino (80), Súper Carnívora (85) y Criolla Chuquisaqueña (85).
- **Cuentas de cliente**: el cliente crea su cuenta o inicia sesión (botón "Iniciar sesión" arriba y en el hero). Para confirmar un pedido la sesión es obligatoria; la API rechaza pedidos sin sesión (401).
- "Mis pedidos": el cliente ve la lista de sus pedidos y el seguimiento con estados: esperando pago, pago en revisión, confirmado, en preparación, en camino / listo para recojo, entregado, cancelado.
- Pedido con dos formas: **delivery por motito** (pide dirección) o **recojo en el local**.
- Pago **solo con QR**: el cliente escanea el QR y sube la foto de su comprobante.
- El dueño (o un empleado con permiso `pagos.confirmar`) acepta o rechaza el comprobante.
- Panel del local con CRUD completo:
  - **Pedidos**: listar, filtrar, editar datos del cliente, cambiar estado, confirmar/rechazar pago, ver comprobante y borrar.
  - **Productos**: crear, editar (nombre, precio, tipo pizza/slice, ingredientes, destacado, foto) y borrar. El menú se guarda en D1 y se actualiza al instante.
  - **QR y pago**: subir, cambiar o quitar el QR y editar la nota de pago.
  - **Usuarios** (solo dueño): crear, editar, activar/desactivar y borrar empleados (con acciones `pedidos.ver`, `pedidos.gestionar`, `pagos.confirmar`, `productos.gestionar`, `qr.gestionar`) y clientes.
- Sin emojis: todos los iconos son de Material con colores de la marca.

## Estructura

```
data/menu.json            Fuente de verdad del menú (el backend lo embebe al compilar)
app/                      App Flutter (código en app/lib)
  lib/main.dart           Inicio y tema
  lib/home_page.dart      Pantalla principal (hero, promo, menú, cómo pedir, pie)
  lib/order_dialogs.dart  Modales: carrito/checkout, pago QR + comprobante, mis pedidos, cómo pedir
  lib/auth_dialogs.dart   Modales: iniciar sesión / crear cuenta y mi cuenta
  lib/admin_dialogs.dart  Modales: login del local, panel (pedidos, productos, QR, usuarios), comprobante, editar pedido, usuario, producto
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
  migrations/0002_crud_y_clientes.sql  Productos, teléfono/rol cliente y pedidos ligados a su dueño
  wrangler.toml           Bindings: DB (D1) y KV (los secretos van aparte con `wrangler secret put`)
web/                      Build web de Flutter (lo que se publica en Cloudflare Pages)
.github/workflows/build.yml  Compila Android, web, Windows, Linux, macOS e iOS en GitHub Actions
scripts/
  smoke-test.mjs          Prueba de humo contra la API desplegada (60 checks, limpia sus datos de prueba)
  make-icons.py           Genera iconos PWA, Android y Windows
  sync-data.mjs           Valida data/menu.json
```

## Cambiar precios o pizzas

Lo normal es hacerlo desde la app: **Panel del local → Productos** (crear, editar, borrar, cambiar foto). Los cambios se guardan en D1 y se ven al instante en web, móvil y PC.

`data/menu.json` solo se usa como menú inicial: el Worker lo embebe y lo copia a la tabla `productos` la primera vez que la tabla está vacía. Si quieres cambiar el menú inicial, edita `data/menu.json`, valida con `node scripts/sync-data.mjs`, reconstruye y despliega el Worker (`cd backend && worker-build --release && npx wrangler deploy`).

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

# iOS / macOS / Linux: se compilan solos en GitHub Actions (ver abajo)
```

## Compilar para todas las plataformas (GitHub Actions)

Cada push a `main` (o cuando lo lanzas a mano en Actions → Compilar app) genera los binarios de **Android, web, Windows, Linux, macOS e iOS** en la pestaña **Actions → Compilar app**. Se descargan como artefactos (zip/apk). iOS sale sin firmar (`--no-codesign`): para instalarlo en un iPhone hay que abrirlo con Xcode en una Mac y firmar con una cuenta de Apple. En un repo público los minutos son gratis.

Binarios ya generados en `dist/` (no se suben al repo): `dist/forno-urbano-android.apk` y `dist/forno-urbano-windows.zip` (descomprimir y ejecutar `forno_urbano.exe`). Los de Linux, macOS e iOS están en los artefactos de GitHub Actions.

La URL de la API está en `app/lib/api.dart` (`kApiBase`). Se puede cambiar sin tocar código con `--dart-define=API_BASE=https://...`.

## API (Worker Rust)

Todas las rutas bajo `/api`. Respuestas JSON; imágenes (QR y comprobantes) se guardan como bytes en KV.

| Método | Ruta | Uso |
|---|---|---|
| GET | `/api/health` | Estado del servicio |
| GET | `/api/menu` | Menú (desde D1) y datos del negocio |
| GET | `/api/config` | `qr_disponible` y `pago_nota` (solo D1, no toca KV) |
| GET | `/api/qr` | Imagen del QR de pago |
| GET | `/api/productos/:id/imagen` | Imagen subida de un producto |
| POST | `/api/auth/register` | Crear cuenta de cliente (devuelve token) |
| POST | `/api/auth/login` | Login de cliente, empleado o dueño |
| GET | `/api/auth/me` | Usuario y acciones |
| PATCH | `/api/auth/me` | Editar mi nombre, teléfono o contraseña |
| POST | `/api/orders` | Crear pedido (**requiere sesión**) |
| GET | `/api/mis-pedidos` | Mis pedidos (requiere sesión) |
| GET | `/api/orders/:codigo` | Ver pedido (solo el dueño del pedido o personal con `pedidos.ver`) |
| POST | `/api/orders/:codigo/comprobante` | Subir comprobante (data URL base64; solo el dueño del pedido o personal con `pagos.confirmar`) |
| GET | `/api/admin/orders` | Listar pedidos (`pedidos.ver`) |
| PATCH | `/api/admin/orders/:codigo` | Cambiar `estado`/`pago_estado` o editar nombre, teléfono, dirección y notas |
| DELETE | `/api/admin/orders/:codigo` | Borrar pedido y su comprobante (`pedidos.gestionar`) |
| GET | `/api/admin/orders/:codigo/comprobante` | Ver comprobante (requiere sesión) |
| POST | `/api/admin/products` | Crear producto (`productos.gestionar`) |
| PATCH/DELETE | `/api/admin/products/:id` | Editar / borrar producto (`productos.gestionar`) |
| POST | `/api/admin/qr` | Subir/cambiar QR (`qr.gestionar`) |
| DELETE | `/api/admin/qr` | Quitar el QR (`qr.gestionar`) |
| PUT | `/api/admin/settings` | Guardar nota de pago (`qr.gestionar`) |
| GET/POST | `/api/admin/users` | Listar/crear usuarios y clientes (solo dueño) |
| PATCH/DELETE | `/api/admin/users/:id` | Editar (permisos, clave, teléfono, activo) / borrar (solo dueño) |

### Backend en local o despliegue

```bash
cd backend
worker-build --release
npx wrangler deploy

# migraciones de D1 (ya aplicadas)
npx wrangler d1 migrations apply fornourbano --remote

# prueba de humo contra la API desplegada (pide la contraseña del dueño por variable)
ADMIN_PASS=tu_clave node --dns-result-order=ipv4first scripts/smoke-test.mjs
```

Bindings en `backend/wrangler.toml`:
- `DB`: D1 `fornourbano`
- `KV`: namespace `FORNO_KV` (QR y comprobantes)
- Secretos cifrados (no están en el repo): `JWT_SECRET` y `ADMIN_PASSWORD`. Se cargan una vez con `npx wrangler secret put JWT_SECRET` y `npx wrangler secret put ADMIN_PASSWORD` (en `backend/`). Si cambias `JWT_SECRET`, todas las sesiones abiertas se cierran y hay que volver a iniciar sesión.

## Inicio de sesión

- **Clientes**: botón "Iniciar sesión" en el hero (o el icono de persona arriba a la derecha). Ahí mismo se crea la cuenta. Sin sesión solo se ve el menú: no aparecen "Agregar", el carrito, "Mi pedido" ni "Mis pedidos". El carrito se limpia al cerrar sesión.
- **Local**: botón de candado arriba a la derecha o "Panel del local" en el pie. Usuario: `admin`. La contraseña no está escrita en el repo: se cambió al pasar `ADMIN_PASSWORD` a secreto. Para cambiarla de nuevo: inicia sesión como `admin` en la app → icono de persona → "Mi cuenta" → Nueva contraseña, o `npx wrangler secret put ADMIN_PASSWORD` para futuras instalaciones.
- Primero sube el **QR de pago real** en la pestaña "QR y pago". Hoy no hay QR cargado: los clientes ven el aviso y pueden pedirlo por WhatsApp o pagar en el local.

## Plan gratis de Cloudflare (uso actual)

- **Pages**: hosting del build web de Flutter (ilimitado en estáticos).
- **Workers**: 100 000 peticiones/día. La app hace ~2 al abrir (menú + config).
- **D1**: 5 millones de lecturas/día y 100 000 escrituras/día.
- **KV**: 100 000 lecturas/día y 1 000 escrituras/día. Solo se lee al mostrar el QR o un comprobante; `/api/config` ya no lee KV (usa la tabla `ajustes` de D1).
- El panel se actualiza cada 12 s y el seguimiento cada 8 s mientras la ventana está abierta.

## Pendientes (dependen del negocio)

- Subir el QR de pago real desde el panel (si no, el cliente no puede pagar).
- Reemplazar las fotos generadas por fotos reales del negocio (las del menú impreso no sirven porque traen texto encima).
- iOS: firmar `forno-urbano-ios.zip` con Xcode en una Mac para instalarlo en un iPhone.
