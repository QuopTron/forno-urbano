# Forno Urbano · Plan de roles y plataforma

Estado: roles confirmados (22 dic 2026). Fases 1A, 1B, 1C, 2, 3, 4, 5, 6 y 7 hechas y desplegadas (26 dic 2026).

Regla de código acordada: cada archivo nuevo tiene máximo 150 líneas, variables en español, comentarios que explican qué hace y buenas prácticas de Rust y Flutter.

## 1. Lo que ya existe

- **Backend:** Worker en Rust sobre Cloudflare (D1 + KV + JWT). Roles actuales: `dueno`, `empleado` (con 5 permisos) y `cliente`.
- **App Flutter:** web, Android, iOS, Windows, macOS, Linux. Portada con hero, menú con visor 3D, promo del slice, "cómo pedir" y pie.
- **Pedidos:** carrito, checkout delivery/recojo, pago por QR con comprobante, seguimiento y "mis pedidos" ya funcionan, pero están ocultos sin sesión.
- **Panel del local:** pedidos, productos, QR, usuarios (crear empleados y clientes).
- **Visor 3D (`app/assets/pizzas3d/viewer.html`):** malla de pizza generada desde la foto de cada pizza. En el menú (modo tarjeta) la pizza ya es entera; en la vista grande muestra 8 porciones con corte. Solo existe modelo para las 7 pizzas; el slice usa fotos de porción. Funciona en web y móvil (iframe / WebView); en Windows no hay visor.
- **Lo que falta para lo pedido:** 4 roles nuevos, diseño de horno, página pública con datos del negocio configurables, registro con correo y mapa, ubicaciones guardadas, personalización de pizza (porciones y aditamentos), pago en efectivo, rol motociclista, cocina con tiempos/alarmas, egresos/ganancias/estadísticas, caja y rol root.

## 2. Roles (propuesta)

| Rol | Quién | Puede | No puede |
|---|---|---|---|
| **Cliente** | Usuario normal registrado | Ver negocio y menú, carrito, pedidos, registro/editar datos, 1–3 ubicaciones (casa/oficina/otro), pagar QR o efectivo, ver estado | Ver panel, precios de delivery internos, ganancias |
| **Dueño** | Dueño del negocio | Todo lo del negocio: menú/productos, datos públicos (correo, WhatsApp, TikTok, ubicación, misión, visión), precios y reglas (porciones mín/máx, aditamentos, tiempos, delivery), QR, pedidos, cocina, empleados y motociclistas, egresos, ganancias, estadísticas, puntos rojos | Nada del negocio le está vedado |
| **Empleado** | Personal del local | Ver y gestionar pedidos, cocina (tiempos), confirmar según lo que el dueño active | Ganancias, egresos, configuración, usuarios |
| **Motociclista** | Repartidor | Ver pedidos de delivery que le tocan, avisar "salí" / "llegué", poner precio de delivery si el dueño lo activa | Resto del panel |
| **Root** | Administrador de la plataforma (tú) | Reportes de errores, caja (abrir/cerrar/arqueos), soporte del sitio; carga los modelos 3D de aditamentos | — |

Confirmado: los 4 roles del negocio son cliente, dueño, empleado y motociclista. Root va aparte, como rol de plataforma (se crea con la variable `ROOT_PASSWORD`; no lo gestiona el dueño).

## 3. Fases

### Fase 1 · Base visible (empezar aquí)
- Roles nuevos en backend y app (cliente, dueño, empleado, motociclista + root).
- Diseño "horno" minimalista 2D/3D: escena procedural en Three.js en blanco/negro/gris, reutilizada en todas las vistas; respaldo estático donde no haya WebGL.
- Pizzas 3D enteras (sin cortes) y un poco más grandes en el menú; los cortes solo aparecen en el paso de elegir porciones. El slice conserva sus porciones.
- Vista pública sin sesión: solo datos del negocio que el dueño configura (correo, WhatsApp, TikTok, ubicación, misión, visión, historia, horario) y menú hermoso, sin carrito.
- Cliente con sesión: menú adaptable al dispositivo (compacto en celular), precio + botón de carrito, barra flotante tipo burbuja con carrito y cuenta.

### Fase 2 · Cuenta y ubicaciones
- Registro de cliente: nombre, correo, teléfono, contraseña. Sin SMTP por ahora.
- Mapa interactivo de Sucre (OpenStreetMap, sin clave) para guardar 1–3 ubicaciones con nombre (casa, oficina, otro) y editarlas.
- Editar datos del perfil. Cuando haya SMTP: cambio de correo con código.

### Fase 3 · Pedido personalizado
- Carrito flotante con vista propia.
- Paso de pizza: modelo entero + animación 3D de porciones; elegir cantidad entre mínimo y máximo que defina el dueño (por defecto 6 a 8, nunca menos de 6).
- Aditamentos 3D dispersos con animación (carne, choclo, etc.). El dueño define cuáles; root sube los modelos.

### Fase 4 · Checkout y pago
- Delivery (ubicación guardada) o recojo (con anticipación).
- QR: el dueño sube la foto de su QR; el cliente paga y sube el comprobante. Efectivo: monto exacto o indica con cuánto paga.
- Delivery: precio fijo, promedio o por km (configurable por el dueño).
- Validación del pago, estados y aviso al cliente.

### Fase 5 · Cocina y delivery
- Cocina para dueño/empleado: aceptar pedido, preparar, ingredientes y tiempos por pizza, varios temporizadores con alarma (meter/sacar, cuál va primero).
- Motociclista: pedidos asignados, "salí"/"llegué", precio de delivery propio si el dueño lo permite. Sin mapa en vivo (ahorra peticiones).
- Empleados: solo pedidos; permisos acotados por el dueño.

### Fase 6 · Gestión del negocio
- Configuración completa: datos públicos, reglas del menú, QR, delivery, usuarios.
- Egresos por grupos, ganancias, estadísticas, "puntos rojos" (dónde falla).
- Caja: abrir/cerrar/arqueos.

### Fase 7 · Root
- Reportes de errores de la app, administración de plataforma, caja si va aparte del dueño.

## 4. Decisiones técnicas propuestas

- **Horno:** escena procedural en Three.js (geometría simple, cámara ortográfica, tonos blanco/negro/gris) embebida con el mismo envoltorio del visor 3D. Una sola escena reutilizada; sin librerías extra.
- **Pizzas:** un solo `viewer.html` con modos: entera (por defecto), porciones (solo en el paso de personalizar) y aditamentos. Aumentar tamaños del menú ~10–15 %.
- **Mapa:** `flutter_map` + OpenStreetMap (gratis, sin API key, encaja con los planes gratuitos).
- **Correo:** nuevo campo `email` en usuarios; el registro pide correo y el login acepta correo o usuario. Sin envío de correos hasta que se pida SMTP.
- **Imágenes y modelos:** KV/R2 como hoy; el root sube modelos de aditamentos y el dueño solo elige entre los disponibles.
- **Datos:** se mantiene el modelo de un negocio; se agregan tablas para ubicaciones, aditamentos, egresos y caja.

## 5. Decisiones confirmadas

- Roles del negocio: cliente, dueño, empleado y motociclista. Root aparte (plataforma).
- Mapa: OpenStreetMap con `flutter_map` (gratis, sin clave).
- Root se crea con `ROOT_PASSWORD` y no aparece ni se edita desde el panel del dueño.
- Caja y login con correo se definen en sus fases (propuesta: caja para dueño y root; login con correo en la Fase 2).

## 6. Avance

### Fase 1A (hecha, 22 dic 2026)
- Horno minimalista 2D/3D en Three.js (`app/assets/pizzas3d/horno.html`, 148 líneas) con brasas y paralaje. Se usa de fondo en la portada (web, Android, iOS); en escritorio queda la foto.
- Pizzas 3D enteras por defecto en el visor grande; las porciones solo salen con `cortes=1`. Modelos del menú más grandes (190/160/138 px).
- Sección pública "Sobre nosotros" (historia, misión, visión, contacto con WhatsApp, correo, TikTok y ubicación) visible solo sin sesión.
- Datos del negocio configurables: `PUT /api/admin/negocio` (solo dueño), guardados en `ajustes` y mesclados sobre `data/menu.json`; pestaña "Negocio" en el panel del dueño.
- Roles: se puede crear "Motociclista" desde el panel; root protegido; banderas `es_motociclista` y `es_root` en la API.
- Verificado: `cargo check` (wasm), `flutter analyze` sin errores y capturas en local (PC, móvil, horno, pizza entera/porciones). Backend sin desplegar; build de `web/` sincronizado.

### Fase 1B (hecha, 22 dic 2026)
- Vista del cliente con sesión (`vista_cliente.dart`, 114 líneas): cabecera con el horno, modelo 3D y saludo; menú adaptable (`menu_cliente.dart`, 49): lista compacta en celular (≤900 px) y dos columnas expandidas en PC.
- Cada plato (`plato_cliente.dart`, 103 + `boton_carrito.dart`, 87): pizza 3D entera, ingredientes, precio y botón "Agregar" que pasa a contador menos/más; el slice se muestra con su foto.
- Barra flotante tipo burbuja (`barra_burbuja.dart`, 148): Menú, Carrito con contador, Pedidos con aviso y Cuenta. Reutiliza los diálogos existentes de carrito, pago, seguimiento y cuenta.
- Al iniciar sesión como cliente, la app entra directo a esta vista; al cerrar sesión vuelve a la portada pública.
- Servidor local de prueba ampliado con login demo (`/api/auth/login`, `/api/auth/me`); solo para desarrollo.
- Verificado con capturas: login demo → vista cliente en PC y móvil, agregar dos pizzas, contador, diálogo del carrito y barra burbuja.

### Fase 2 (hecha, 22 dic 2026)
- Backend: migración `0003_email_y_ubicaciones.sql` (columna `email` única + tabla `ubicaciones`, tope de 3 por cliente). `ubicaciones.rs` (145 líneas) y `ubicacion_reglas.rs` (88): GET/POST `/api/ubicaciones` y PATCH/DELETE `/api/ubicaciones/:id`, con etiquetas casa/oficina/otro y coordenadas validadas.
- Registro con nombre, correo, teléfono (obligatorio) y contraseña; el usuario interno sale del correo. El login acepta correo o usuario. El perfil deja editar el correo (sin código por ahora; se pedirá cuando haya SMTP).
- App: `flutter_map` + `latlong2` con OpenStreetMap (centrado en Sucre, sin clave). Archivos nuevos: `ubicacion.dart` (38), `mapa_ubicacion.dart` (66), `ubicacion_editor.dart` (149), `ubicaciones_dialog.dart` (114) y `fila_ubicacion.dart` (81).
- Editor con tipo, nombre, dirección y mapa para marcar el punto; lista con editar/borrar y máximo 3. Al registrarse sin ubicaciones se abre "Mis ubicaciones" para marcar la primera. "Mi cuenta" muestra el correo y tiene el botón "Mis ubicaciones".
- Verificado en local con capturas: registro de cuenta nueva (abre ubicaciones vacío), lista, crear con punto en el mapa, editar, borrar y vista móvil. `cargo check` (wasm) y `flutter analyze` sin errores; build local en `.freebuff/web-local/` y build normal sincronizado en `web/` (0 referencias a localhost).
- Pendiente: desplegar el Worker y aplicar la migración D1 para usarlo en producción (cuando se pida).

### Fase 3 (hecha, 22 dic 2026)
- Datos y backend: `data/menu.json` tiene las reglas `porciones_min` (6), `porciones_max` (8), el catálogo de 8 aditamentos con precio y los activos. `menu_reglas.rs` (71 líneas) valida porciones de 6 a 12 y los aditamentos activos en `PUT /api/admin/negocio`. `pedido_reglas.rs` (134) valida porciones y aditamentos, agrupa líneas iguales y suma los extras al precio en `POST /api/orders`.
- Visor 3D: `viewer.html` acepta `porciones` (2 a 12) y `aditamentos`; `aditamentos.js` (133) dibuja los 8 modelos (carne, choclo, queso, pepperoni, aceitunas, cebolla, tocino, pimentón). Las porciones se juntan y los aditamentos caen con animación de entrada. La app web actualiza el visor con `postMessage` (`pizza3d_view_web.dart`, 117) y el celular con `actualizarPizza3d` (`pizza3d_view_mobile.dart`, 82). Versión del visor: 6.
- Carrito por líneas (`carrito.dart`, 64): cada pizza guarda porciones y aditamentos, y el precio suma los extras. Archivos nuevos del cliente: `aditamento.dart` (23), `personalizar_dialog.dart` (150; modelo entero, chips de porciones y aditamentos, agrega al carrito), `opcion_pildora.dart` (49), `visor_pizza.dart` (34), `vista_carrito.dart` (138; vista propia con total y "Continuar" hacia el checkout) y `fila_carrito.dart` (116). "Agregar" en una pizza abre la personalización; el slice se agrega directo. El seguimiento muestra porciones y aditamentos.
- Panel del dueño: `reglas_menu.dart` (136), dentro de la pestaña "Negocio", para cambiar el mínimo/máximo de porciones y los aditamentos activos.
- Verificado en local con capturas (PC y móvil): pizza entera → 8 porciones animadas → aditamentos 3D cayendo → carrito con "8 porciones · Con Carne, Choclo" y total Bs 85 → checkout → pedido creado en el servidor demo con porciones y aditamentos. `cargo check` (wasm) y `flutter analyze` sin errores; build local en `.freebuff/web-local/` y build normal sincronizado en `web/`.
- Pendiente: desplegar el Worker y la migración para producción. La pestaña de reglas del dueño no se probó en local (el servidor demo no tiene rol dueño).

### Fase 4 (hecha, 24 dic 2026)
- Backend: migración `0004_checkout_pago.sql` con `pago_metodo` (qr | efectivo), `envio`, `paga_con` y `recojo_hora` en `pedidos`. Nuevo `checkout_reglas.rs` (114 líneas): precio de envío `fijo` (monto único), `por_km` (precio base + tarifa por km según la distancia entre el local y el punto del cliente) o `promedio` (punto medio entre el fijo y el de por km); valida el pago en efectivo (monto exacto o con cuánto paga, nunca menor al total) y la hora de recojo "HH:MM". `PUT /api/admin/negocio` acepta `delivery_modo`, `delivery_precio` y `delivery_por_km`. `POST /api/orders` suma el envío al total, crea los pedidos en efectivo con estado nuevo `por_confirmar` (sin comprobante) y guarda `paga_con` y `recojo_hora`. Al aceptar el pago, el pedido en efectivo pasa a confirmado; al rechazarlo se cancela. Un pedido en efectivo no acepta comprobante.
- Datos y demo: `data/menu.json` trae `delivery_modo: "fijo"`, `delivery_precio: 10` y `delivery_por_km: 2` (el dueño lo cambia en el panel). `.freebuff/pedidos_demo.py` copia las mismas reglas de envío y pago en efectivo para las pruebas locales.
- App: `models.dart` (`Negocio.deliveryModo/Precio/PorKm`; `Pedido.pagoMetodo/envio/pagaCon/recojoHora`, `esEfectivo`, `cambio`, `subtotal`) y `api.dart` (`createOrder` con `pagoMetodo`, `pagaCon`, `lat/lng`, `recojoHora`). Archivos nuevos: `entrega_reglas.dart` (45; distancia y precio de envío igual que el backend), `checkout_entrega.dart` (128; ubicación guardada u otra dirección + chips de recojo con anticipación), `checkout_pago.dart` (96; QR o efectivo con monto y cambio), `checkout_partes.dart` (54; resumen productos/envío/total) y `reglas_delivery.dart` (135; precio de envío en la pestaña "Negocio" del dueño). El checkout (`order_dialogs.dart`) elige entre las ubicaciones guardadas o "Otra dirección", deja elegir lo antes posible / 30 min / 1 hora / 2 horas para recojo, pago QR o efectivo (vacío = monto exacto), y muestra subtotal, envío y total antes de confirmar.
- Pago y seguimiento: `PayDialog` tiene modo efectivo ("Pago en efectivo", cuánto paga y su cambio, aviso de que el local revisará el pedido, sin QR ni comprobante). `TrackDialog` muestra envío, hora de recojo y método de pago con cambio, y usa los pasos por confirmar → confirmado → en preparación → en camino/listo → entregado. `admin_dialogs.dart`: los pedidos muestran método de pago, envío, recojo y paga con/cambio; el filtro "Por confirmar" incluye pedidos en efectivo; botones "Aceptar pedido"/"Rechazar" y "Recibí el efectivo".
- Verificado en local con capturas (PC y móvil): delivery a "Mi casa · Av. Calvo 123" con envío Bs 10 y total Bs 95; efectivo con Bs 100 → cambio Bs 5 → pedido creado en el servidor demo (`pago_metodo: efectivo`, `envio: 10`, `paga_con: 100`, `estado: por_confirmar`); recojo con "En 1 hora" y monto exacto → pedido con `recojo_hora` y `envio: 0`; seguimiento con Envío, Pago y cambio; checkout en celular (390 px). Por API, un pedido sin método de pago sigue saliendo con QR y `esperando_pago`. `cargo check` (wasm) y `flutter analyze` sin errores; build local en `.freebuff/web-local/` y build normal sincronizado en `web/` (0 referencias a localhost).
- Pendiente: desplegar el Worker y aplicar la migración 0004 para producción (cuando se pida). El panel del dueño (reglas de envío y pedidos en efectivo) no se probó en pantalla porque el servidor demo solo tiene rol cliente. El flujo QR en pantalla no se volvió a probar (su código no cambió; solo se agregaron guardas para efectivo).

### Fase 5 (hecha, 24 dic 2026)
- Backend: migración `0005_cocina_delivery.sql` con `moto_id`, `moto_estado` (asignado | salio | llego | entrego) y `moto_precio` en `pedidos`. Nuevo `moto_reglas.rs` (66 líneas): valida el avance del motociclista (salir → llegar → entregar), su precio de delivery (0 a 200) y los ajustes del negocio `horno_min` (1 a 20 minutos) y `moto_precio_activo` (sí/no) en `PUT /api/admin/negocio`.
- API: `GET /api/admin/motos` (motociclistas activos), `GET /api/moto/pedidos` (pedidos asignados al motociclista con sesión) y `PATCH /api/moto/pedidos/:codigo` (acción salir/llegar/entregar y precio propio). `PATCH /api/admin/orders/:codigo` acepta `moto_id` y `quitar_moto` (solo delivery abierto y motociclistas activos). `GET /api/auth/me` ahora devuelve solo las acciones permitidas al empleado (el dueño ve todas).
- Datos y demo: `data/menu.json` agrega `horno_min: 4` y `moto_precio_activo: true`. El servidor local tiene roles de prueba (`admin` dueño, `cocina` empleado con 3 permisos, `moto` motociclista) en `.freebuff/admin_demo.py`.
- App: cocina (`cocina_tab.dart`, `cocina_pedido.dart`, `cocina_item.dart`, `cocina_acciones.dart`, `cocina_alarmas.dart`, `cocina_reglas.dart` y `temporizadores_cocina.dart`): pestaña "Cocina" en el panel (dueño y empleados), pedidos por aceptar → por preparar → en el horno; cada línea muestra porciones, aditamentos e ingredientes; "Meter al horno" abre temporizadores simultáneos ordenados por el que sale primero, con cuenta regresiva y alarma (aviso, sonido del sistema y vibración) al terminar; "Sacar" marca la pizza lista y "Listo para recojo" cierra los pedidos de recojo.
- Motociclista: vista propia al iniciar sesión (`vista_moto.dart`, `cabecera_moto.dart`, `pedido_moto.dart`, `detalle_moto.dart`, `precio_moto_dialog.dart`): pedidos de delivery asignados, dirección, total y efectivo a cobrar, "Salí a entregar", "Llegué", "Entregado" y precio de delivery propio si el dueño lo permite. El panel (`asignar_moto.dart`) asigna o quita el motociclista desde el pedido. El dueño configura los minutos en el horno y el permiso de precio en "Negocio" (`reglas_moto.dart`).
- Verificado en local con capturas: cocina con pedido en efectivo (aceptar, empezar a preparar, meter al horno, cuenta regresiva, alarma a los 60 s, sacar y pizza lista), asignación del moto desde el panel, vista del moto (precio Bs 15, salí, llegué, entregado) en PC y en celular (390 px), tarjeta del pedido entregado con "Moto: Moto Demo · Entregado · Delivery Bs 15" y sección "Cocina y motociclista" del dueño. Prueba de API del servidor demo: pedido → cocina → moto → entregado, y pedido ajeno rechazado con 403. `cargo check` (wasm) y `flutter analyze` sin errores ni warnings; builds local y normal sincronizados (0 referencias a localhost).
- Pendiente: desplegar el Worker y aplicar la migración 0005 para producción (cuando se pida). El guardado real de `horno_min` y `moto_precio_activo` no se probó contra la API (el servidor demo no implementa `PUT /api/admin/negocio`). La cocina no se probó en tamaño celular.

### Fase 6 (hecha, 24 dic 2026)
- Backend: migración `0006_gestion_caja.sql` con la tabla `egresos` (grupo, descripción, monto, fecha), la tabla `caja_sesiones` (apertura, cierre, esperado, contado, diferencia, nota) y la columna `pago_confirmado_en` en `pedidos` (momento UTC en que se confirmó el pago; la caja cuenta el efectivo cobrado desde que se abrió). Módulos nuevos: `gestion_reglas.rs` (validaciones de egresos, montos y fechas, y fecha local de Bolivia UTC-4), `gestion_calculo.rs` (ganancias, pedidos, más vendidos, egresos por grupo y por día), `puntos_rojos.rs` (avisos automáticos), `egresos.rs`, `caja.rs`, `caja_datos.rs` y `gestion.rs`. Todo es solo para el dueño (helper `solo_dueno` en `lib.rs`).
- API: `GET /api/admin/gestion?desde=&hasta=` devuelve ganancias (ventas, cobrado, por cobrar, egresos y neto), pedidos (total, entregados, cancelados, delivery, recojo y ticket promedio), egresos por grupo, los 5 platos más vendidos, ventas y egresos por día, y puntos rojos. `GET/POST/DELETE /api/admin/egresos` (grupos: insumos, personal, servicios, delivery, otros). `GET /api/admin/caja`, `POST /api/admin/caja/abrir` (fondo inicial 0 a 100 000) y `POST /api/admin/caja/cerrar` (efectivo contado y nota; esperado = fondo + efectivo cobrado en la sesión; diferencia = contado − esperado; guarda el arqueo). Los pedidos cancelados o con pago rechazado no cuentan como venta.
- Puntos rojos (dónde falla): cancelaciones (25 % o más del total, con al menos 2), comprobantes rechazados, delivery confirmado sin motociclista, entregas de más de 90 minutos, caja cerrada con pedidos en efectivo y egresos sin ingresos cobrados. Nivel alto o medio, ordenados por gravedad.
- App: pestaña "Gestión" en el panel del dueño (`gestion_tab.dart`, 150 líneas) con secciones Resumen, Egresos y Caja, y período Hoy, 7 días o Mes. Archivos nuevos: `gestion_grupos.dart`, `gestion_modelos.dart`, `caja_modelos.dart`, `piezas_gestion.dart` (título de sección, fila de métrica, texto de diferencia), `resumen_gestion.dart`, `resumen_listas.dart`, `barras_por_dia.dart`, `egresos_gestion.dart`, `fila_egreso.dart`, `egreso_dialog.dart`, `caja_gestion.dart`, `abrir_caja_dialog.dart` y `cerrar_caja_dialog.dart`; `api.dart` suma 7 métodos y `admin_dialogs.dart` inserta la pestaña entre Negocio y Usuarios. Estilo "0 cards": líneas finas y tipografía, con barras simples de ventas y egresos por día.
- Demo local: `.freebuff/gestion_demo.py`, `puntos_rojos_demo.py`, `caja_demo.py`, `datos_fase6.py` (4 pedidos, 4 egresos, un arqueo con sobrante y una caja abierta con efectivo cobrado), `prueba_fase6.py` y `flujo_fase6.py`; el servidor demo guarda `pago_confirmado_en` al confirmar el pago y el login de cliente reinicia pedidos, egresos y cajas.
- Verificado: `cargo check` (wasm) sin warnings; `flutter analyze lib` sin errores ni warnings; `prueba_fase6.py` (cliente y empleado reciben 403 en gestión, egresos y caja; validaciones; alta y baja de egresos; abrir y cerrar caja con esperado 270, contado 275 y diferencia 5; resumen con cobrado 170, egresos 130, neto 40, más vendidos y puntos rojos). Capturas CDP en PC (1280×1500) y móvil (390×844): resumen con 4 pedidos (ventas Bs 501, cobrado Bs 501, egresos Bs 195, neta Bs 306, ticket Bs 167), puntos rojos (comprobante rechazado y delivery sin moto), crear y borrar egreso (grupo Servicios, Bs 45), cierre de caja con "Faltó Bs 10" y nota, arqueos en el historial, abrir caja con fondo Bs 80, y las tres secciones en móvil (la pestaña Gestión aparece al desplazar la fila de pestañas). Builds local y normal sincronizados (0 referencias a localhost).
- Pendiente: desplegar el Worker y aplicar las migraciones 0003 a 0006 en producción (cuando se pida). La API de egresos, caja y gestión no se probó contra D1 real (solo con el servidor demo en memoria). El botón para editar un egreso no existe: se borra y se anota de nuevo.

### Fase 7 (hecha, 24 dic 2026)
- Backend: migración `0007_root_reportes.sql` con la tabla `reportes_errores` (autor, rol, mensaje, pantalla, versión, estado `nuevo | revisando | resuelto`, nota, `creado_en` y `resuelto_en`). Nuevos `reportes_reglas.rs` (39 líneas: mensaje 5 a 1000, pantalla 60, versión 20, nota 500, estados válidos), `reportes.rs` (145), `root.rs` (80: resumen de usuarios por rol, pedidos con ventas y reportes por estado) y `root_usuarios.rs` (98: listar cuentas y activarlas o desactivarlas). `lib.rs` agrega `solo_root` (403 "Solo el administrador de la plataforma...").
- API: `POST /api/reportes` (cualquier usuario con sesión; 201), `GET /api/root/reportes?estado=` (solo root, últimos 200), `PATCH /api/root/reportes/:id` (estado y nota; `resuelto_en` se fija al resolver y se limpia al reabrir), `GET /api/root/resumen`, `GET /api/root/usuarios` y `PATCH /api/root/usuarios/:id` (`{activo}`; nunca la cuenta root).
- App: al entrar como root se abre `vista_root.dart` (149 líneas) con el resumen (`root_resumen.dart`, `root_resumen_modelos.dart`), la lista de reportes con filtro por estado (`root_reportes.dart`) y el detalle con nota y botones "Revisando" / "Resolver" (`reporte_detalle_dialog.dart`), y las cuentas con interruptor activar/desactivar (`root_usuarios.dart`). Modelos en `root_modelos.dart`; cabecera en `cabecera_root.dart`. `api.dart` suma 6 métodos.
- Reportar un error: `reportar_error_dialog.dart` envía el mensaje (y la pantalla) a `POST /api/reportes`. Se abre desde "Mi cuenta", desde la cabecera del panel del local (dueño y empleados) y desde la cabecera del motociclista. Al enviar avisa "Reporte enviado. Gracias por avisar.".
- Demo local: `.freebuff/root_demo.py` (121 líneas), rol `root` / `1234` en `admin_demo.py`, y `servidor-local.py` conecta reportes y rutas root; el login de cliente reinicia reportes y reactiva cuentas. Guiones `datos_fase7.py`, `prueba_fase7.py` y `flujo_fase7.py`.
- Verificado: `cargo check` (wasm) sin warnings; `flutter analyze lib` sin errores ni warnings; `prueba_fase7.py` (401 sin sesión; 403 para cliente, empleado y moto en rutas root; 201 al reportar y 400 con mensaje corto; lista con 3 reportes y filtro por estado; 404 y 400 en cambios inválidos; resumen con 5 cuentas, 1 dueño y 1 root; desactivar y reactivar a la clienta; 403 al tocar la cuenta root). Capturas CDP en PC (1280×1500) y móvil (390×844): resumen, lista con Nuevo/Revisando/Resuelto, detalle del reporte, resolución con nota, desactivar cuenta con confirmación y aviso, envío desde "Mi cuenta" con el aviso "Reporte enviado", icono de reporte en el panel del local y en la vista del moto. Builds local y normal sincronizados (0 referencias a localhost).
- Pendiente: desplegar el Worker y aplicar las migraciones 0003 a 0007 en producción (cuando se pida). No se probó contra D1 real. Root solo activa o desactiva cuentas: no edita datos ni contraseñas.

### Fase 1C (hecha, 26 dic 2026)
- Nuevo `cabecera_horno.dart` (53 líneas): banda redondeada con el horno de fondo (Three.js en web/móvil o la foto si no hay WebGL), un degradado oscuro para leer el texto y el contenido encima.
- Panel del local (dueño y empleado): la cabecera de `admin_dialogs.dart` usa `CabeceraHorno` (112 px) con el título, el rol, reportar error, cerrar sesión y cerrar en blanco. El alto del área de pestañas baja de 150 a 214 px de margen para dejar sitio.
- Motociclista: `cabecera_moto.dart` usa `CabeceraHorno` (132 px) con "Mis entregas", nombre, reportar error, actualizar y salir. La lista sigue en la tarjeta clara de abajo.
- Verificado: `flutter analyze lib` sin errores ni warnings; capturas CDP en PC (1280×1500) del panel del dueño y del empleado, y del moto; en móvil (390×844) el panel y el moto. El contenido del panel no se corta en móvil. Builds local y normal sincronizados (0 referencias a localhost).

### Nota del reporte al cliente (hecha, 26 dic 2026)
- Backend: nueva ruta `GET /api/reportes/mios` (`reportes::mios`), solo con sesión; devuelve los últimos 20 reportes del usuario y la nota de root.
- App: `mis_reportes_dialog.dart` (129 líneas) abre desde "Mi cuenta" con el botón "Mis reportes": mensaje, fecha, estado y la nota de root como "Respuesta". `Api.misReportes` suma el método.
- Demo: `root_demo.py` guarda `usuario_id` al crear el reporte y atiende `/api/reportes/mios`; el servidor local exige sesión en esa ruta. Guiones nuevos: `.freebuff/prueba_mis_reportes.py`, `.freebuff/semilla_mis_reportes.py` y `.freebuff/flujo_mis_reportes.py`.
- Verificado: `cargo check` (wasm), `flutter analyze lib` sin errores ni warnings, `prueba_mis_reportes.py` (401 sin sesión; cada usuario ve solo lo suyo; root resuelve con nota y su autor la lee) y capturas CDP en PC (1280×1500) y móvil (390×844) del diálogo con estado y respuesta.

### Egresos editables (hecho, 26 dic 2026)
- Backend: `PUT /api/admin/egresos/:id` (`egresos::actualizar`, solo dueño) con las mismas validaciones que al crear; responde 400 si los datos no sirven y 404 si el egreso no existe.
- App: `egreso_dialog.dart` sirve para crear y para corregir (título "Corregir egreso", campos precargados y botón "Guardar cambios"); cada fila tiene un lápiz para editar. `Api.adminActualizarEgreso` suma el método.
- Demo: `gestion_demo.py` y `servidor-local.py` atienden el PUT; `prueba_fase6.py` prueba corregir, validar y un id que no existe; `flujo_fase6.py` suma la fase `egreso_editar` (capturas `f6-5e` y `f6-5f`).
- Verificado: `cargo check` (wasm), `flutter analyze lib` (31 avisos info preexistentes, 0 errores), `prueba_fase6.py` → "egreso corregido" y "ok fase 6 api"; en pantalla, la fila "Gas" pasó a "Gas del local · Bs 40" con el aviso "Egreso corregido" y los totales ya recalculados.
- Se corrigieron las coordenadas viejas de `flujo_fase6.py` y `fase6_comun.py`: la banda del horno de la fase 1C movió las pestañas a y≈211 y los chips a y≈282.

### Despliegue (hecho, 26 dic 2026)
- Worker `forno-urbano-api` publicado en https://forno-urbano-api.guttural-engineer.workers.dev (cuenta de Cloudflare "Guttural Engineer", versión `6ba2d6cb-0a58-4d45-abda-40b9377a046c`).
- Migraciones 0003 a 0007 aplicadas en la base D1 `fornourbano`: tablas `ubicaciones`, `egresos`, `caja_sesiones` y `reportes_errores`, columnas `email`, `pago_metodo`, `envio`, `paga_con`, `recojo_hora`, `moto_id`, `moto_estado`, `moto_precio` y `pago_confirmado_en`.
- Secretos `JWT_SECRET` y `ADMIN_PASSWORD` ya presentes en el Worker.
- Comprobado contra producción: `/api/menu` responde 200; `/api/reportes/mios`, `/api/root/resumen` y `POST /api/reportes` responden 401 sin sesión; `/api/auth/register` responde 400 con datos vacíos.
- Segundo despliegue con los egresos editables: Worker versión `162817bf-8593-4262-b43f-d462d11ad3c5` y sitio nuevo en Pages.
- Sitio estático (`web/`) publicado en Cloudflare Pages, proyecto `fornourbano` (https://fornourbano.pages.dev), rama `main`; la versión en línea ya incluye la fase 1C y "Mis reportes" y apunta a la API de producción.

### Carta con pizzas flotantes (hecho, 27 dic 2026)
- Se quitó el recuadro gris de cada pizza en la carta pública (`home_page.dart`, `_PizzaRow`) y en el menú del cliente con sesión (`plato_cliente.dart`). El visor 3D ya tenía fondo transparente, así que la pizza queda flotando sobre el negro; detrás va solo un resplandor tenue.
- Publicado en https://fornourbano.pages.dev (despliegue `01f93289`); `main.dart.js` en línea con MD5 `6a59666724b75e0ae68f84aebfa351aa`.
- Verificado con capturas en Chrome limpio a 1000 y 500 px de ancho: las 7 pizzas se ven completas y sin recuadro.

### Carta ordenada y porciones por sabor (hecho, 27 dic 2026)
- La carta pasa a dos columnas desde 880 px de ancho; en celular queda una columna. Todas las filas van con la foto a la izquierda, sin alternar lados (`_MenuSection`, `_PizzaRow`).
- La barra superior ya no es semitransparente al bajar: el texto del hero se veía detrás de ella.
- Nuevo widget `slice_strip.dart`: fila con la porción de los 7 sabores y el precio del slice.
- El visor 3D en modo tarjeta entra entero, con aire alrededor (`viewer.html`, `_versionVisor = '10'`). Si el visor no avisa que cargó en 4 s, la app lo recarga una vez.
- Hawaiana y Margarita faltaban en la base D1 (el seed solo corre con la tabla vacía). Se insertaron con `orden` 2 y 3 y los ingredientes en formato JSON. La API ya devuelve las 7 pizzas.
- Publicado en https://fornourbano.pages.dev (despliegue `f700a64b`).

### Costos y ganancia bruta por pizza (hecho, 28 dic 2026)
- El panel del dueño tiene una cuarta pestaña, **Costos**, en Gestión (`costos_pizzas.dart`).
- Muestra por pizza el precio de venta, el costo de ingredientes, la ganancia bruta y el margen en por ciento. Arriba van los totales de una unidad de cada pizza: Bs 550,00 de venta, Bs 248,72 de costo y Bs 301,28 de ganancia.
- Los costos están escritos en el código como constantes. No se editan desde la app.
- Falta el precio del kilo de tomate para la Criolla. La albahaca de la Margarita está estimada.
- Gas, luz y mano de obra no están incluidos: por eso es ganancia bruta.
- Publicado en https://fornourbano.pages.dev (despliegue `efb070d9`).

### Root solo plataforma, sin datos del negocio (hecho, 28 dic 2026)
- `GET /api/root/resumen` ya no devuelve pedidos, ventas ni el nombre del negocio. Solo usuarios por rol y reportes por estado (`backend/src/root.rs`).
- Root ya no puede activar ni desactivar la cuenta del dueño (`backend/src/root_usuarios.rs`). Solo protege antes la cuenta root.
- La vista `root_resumen.dart` quita las filas de Pedidos y Ventas; el modelo `root_resumen_modelos.dart` deja de leer esos campos.
- El rol root no tiene rutas de pedidos, productos, caja, egresos ni negocio: esas rutas responden 403.
- Pruebas CRUD actualizadas: el resumen de root no debe traer `pedidos` ni `negocio`, y desactivar al dueño debe dar 400. Suite completa: 77 ok.

### Carta con estilo cálido y artesanal (hecho, 28 dic 2026)
- Tipografía nueva en toda la app: **Fraunces** (serif) para títulos y **Karla** (sans) para texto. Archivos en `app/assets/fonts/`, declarados en `pubspec.yaml`; `theme.dart` suma `Brand.serif`, `Brand.sans` y `Brand.titulo(...)`.
- Portada: el nombre va en serif grande, la bajada en cursiva serif y el antetítulo en mayúsculas espaciadas.
- Carta: el precio va a la derecha del nombre, como carta de restaurante; los ingredientes quedan en gris suave.
- Cambiados: barra superior, títulos de sección, “Sobre nosotros” (historia en serif), pasos de “¿Cómo pedir?”, pie, cabecera del cliente, platos del cliente y la franja de porciones (nombres en cursiva).
- Revisado con capturas con scroll en PC (1400 px) y celular (390 px). Las capturas sin scroll no muestran la carta: los bloques aparecen al bajar.
- Pendiente: publicar en Pages (no se desplegó) y revisar la vista del cliente con sesión.

### Carta en celular con más aire y panel en serif (hecho, 28 dic 2026)
- Carta del cliente en celular (`plato_cliente.dart` en modo compacto): 15 px entre la pizza y el texto, 7 px entre el nombre y los ingredientes, 13 px antes del precio, ingredientes en 12 px con alto 1.55 y precio en 19 px.
- La lista del celular (`menu_cliente.dart`) suma aire: 18 px arriba y 16 px entre platos.
- El título del panel del dueño pasa a la serif de la marca (`admin_dialogs.dart`).
- Revisado con capturas: vista del cliente con sesión en celular (390 px) y PC (1400 px, dos columnas) y panel del dueño en PC con la pestaña Pedidos. Se usó la API local en el puerto 8789 y un token de prueba en `localStorage`, porque la contraseña real de producción es un secreto de Cloudflare.
- Publicado en https://fornourbano.pages.dev (despliegue `da5eeb86`).

### Portada en diapositivas, carta alternada y contactos (hecho, 28 dic 2026)
- La portada de inicio ahora es un carrusel de tres diapositivas que cambia cada 7 s: marca, pizza del día e historia. Se pausa con el mouse, se cambia con los puntos o con un deslizamiento lateral (`portada_slides.dart`, `portada_paneles.dart`, `portada_pizza.dart`, `portada_historia.dart`, `portada_desliza.dart`). El fondo del horno no cambia entre diapositivas.
- Diapositiva 2: la pizza destacada va en 3D a 300 px en PC y 210 px en celular, sin recuadro ni recorte.
- Diapositiva 3: usa la historia del negocio que ya viene de la API.
- Carta pública: se quitó la grilla de dos columnas. Ahora es una fila ancha por pizza, con la pizza y el texto alternando de lado. La pizza mide 244 px en PC, 152 en tablet y 118 en celular. El precio queda junto al nombre.
- Vista del cliente en PC: cabecera centrada con el título en 46 px y una línea fina; carta de 900 px con filas alternadas, pizza de 210 px en PC y 124 px en celular. El precio y el botón "Agregar" quedan juntos.
- Contactos: se agregó Facebook (https://www.facebook.com/p/Forno-Urbano-61591354356477/) al pie y a "Sobre nosotros" (`openFacebook` en `utils.dart`). El WhatsApp se muestra con el código del país: +591 57884267.
- En celular, la portada ya no muestra el botón de sesión: queda en la barra superior, así los dos botones principales van en una línea.
- Revisado con capturas en PC (1400 px) y celular (390 px), con y sin sesión. En las capturas sin GPU el visor 3D no corre y se ve la foto; el tamaño del 3D hay que verlo en un navegador normal.
- Publicado en https://fornourbano.pages.dev (despliegue `8b18c9e9`).

### Una sola slice que rota y arranque más liviano (hecho, 28 dic 2026)
- La franja de siete porciones se quitó. Ahora la promo muestra una sola slice grande en un círculo, con el nombre en serif, el precio, el sabor actual en cursiva y el botón para agregarla. Cambia de sabor cada 3,5 s con un fundido. Si el dueño sube una foto propia del slice, se usa esa y no rota.
- Siempre rota las siete fotos de porción (Coqueta, Hawaiana, Margarita, Atrevida, Deliciosa, Carnívora y Criolla). No usa `producto.imagen`, porque en producción ese campo apunta a la pizza entera (atrevida.jpg).
- Se borró `slice_strip.dart`.
- Rendimiento web: cada visor 3D de la carta se crea cuando la fila está a menos de una pantalla y media (`_PizzaRow` con `ScrollController`). Antes se creaban los siete al abrir el inicio. El horno de la portada ya se pausaba al salir de pantalla.
- `app/web/index.html` precarga `main.dart.js`, `canvaskit.wasm` y las dos fuentes de la marca para que el arranque sea más rápido.
- Publicado en https://fornourbano.pages.dev (despliegue `132a8ba0`). Commit del rediseño en el repositorio local.

### Un solo acceso y cada rol entra a su vista (hecho, 28 dic 2026)
- El inicio de sesión de clientes y el antiguo "Acceso del local" ahora son el mismo modal (`AuthDialog` en `auth_dialogs.dart`): título "Entrar", campo "Usuario o correo", contraseña y la pestaña "Crear cuenta" para clientes nuevos.
- Se borró el `LoginDialog` de `admin_dialogs.dart`, que pedía solo usuario.
- Al entrar, el rol decide la vista: cliente va a su carta, motociclista a "Mis entregas", root a su panel y dueño o empleado al panel del local. El panel abre en Pedidos para el dueño y en Cocina para el empleado (`_tabInicial` en `admin_dialogs.dart`).
- La barra superior y el pie muestran un solo botón de acceso. El botón "Panel del local" solo aparece con sesión del personal.
- Revisado con capturas en local (API 8789, app 8799): cliente1 va a la carta, moto1 a "Mis entregas", admin abre Pedidos del panel, empleado1 abre Cocina y una contraseña mala muestra el error dentro del modal.
- Sin publicar en Pages y sin commit: falta el pedido del dueño.

### Slice 3D que gira y acceso para agregar (hecho, 28 dic 2026)
- La promo de porción ya no usa foto en un círculo blanco. Ahora es una porción en 3D, sin fondo, que gira una vuelta completa cada 7 s sobre su propio centro (`app/assets/pizzas3d/slice.html`).
- La porción se arma con la misma foto y el mismo recorte que la pizza entera de cada sabor: tapa, borde de corteza, base y las dos caras del corte con queso, miga y base tostada.
- Cada vuelta cambia de sabor (los siete: Coqueta, Hawaiana, Margarita, Atrevida, Deliciosa, Carnívora y Criolla). El visor funde la foto nueva sin recargar.
- Visor nuevo para la app: `slice3d_view.dart` con versión web (`slice3d_view_web.dart`), celular (`slice3d_view_mobile.dart`) y respaldo vacío (`slice3d_view_stub.dart`). Si el equipo no tiene 3D, se ve la foto de la porción.
- El botón "Agregar" ahora pide sesión: si no hay usuario, abre el modal de acceso y, al entrar, agrega la porción (o sigue a la personalización si es pizza). Cambio en `boton_carrito.dart`.
- Revisado con capturas en local: PC 1400 px y celular 390 px, con la porción girando y cambiando de sabor; y el flujo Agregar sin sesión, acceso con `cliente1` y carrito en 1.
- Sin publicar en Pages y sin commit.

### Registro del moto con carnet y pronóstico de ventas (hecho, 28 dic 2026)
- El dueño registra al motociclista con su número de carnet (obligatorio) y la foto del carnet. Backend: migración `0008_moto_carnet.sql` (`ci`, `carnet_subido`), la foto va a KV con la clave `carnet:<id>`, y `GET /api/admin/users/:id/carnet` solo responde al dueño.
- Panel > Usuarios: el formulario muestra "Carnet de identidad" y "Subir foto del carnet" cuando el rol es Motociclista. La lista muestra el CI y un botón para ver la foto (`carnet_dialog.dart`).
- Gestión > Pronóstico: total y promedio de los próximos 7 días con la tendencia de las últimas cinco semanas y el peso de cada día de la semana (`pronostico_gestion.dart`). Con menos de dos semanas de ventas avisa que no hay datos suficientes.
- Probado con la API local 8789: alta sin CI rechazada, alta con CI y foto aceptada, carnet leído (3.192 bytes), CI editado y CI corto rechazado; en la web, la lista con CI, la foto abierta y el formulario del moto.
- El pronóstico se miró con 35 días de pedidos de prueba; después borré esos pedidos y el usuario de prueba.
- Sin publicar en Pages y sin commit al momento de documentar.

### Venta rápida en el local y ventas por empleado (hecho, 28 dic 2026)
- Panel > Venta rápida (`venta_rapida_dialog.dart`): solo la carta. Se toca un producto para sumarlo, se elige Efectivo o QR y se toca "Cobrar". El aviso de la venta muestra el código y el total, y el carrito se vacía para la siguiente venta.
- Backend: `POST /api/admin/venta-rapida` (dueño y empleados con `pedidos.gestionar`) crea el pedido como recojo, pagado y entregado, con el nombre de quien cobra en `usuario_id`. No pide datos del cliente y no admite envío.
- Gestión > Resumen: nueva sección "Ventas por empleado" con el total y la cantidad de cobros de cada cuenta del local (`por_empleado` en `GET /api/admin/gestion`).
- La venta rápida no muestra "Ver comprobante": se cobra en el mostrador, sin foto.
- Probado con la API local 8789: 401 sin sesión, 403 con cliente, 400 con venta vacía, pago inválido o producto inexistente; alta en efectivo (Bs 150 con cambio desde Bs 500) y con QR; resumen con las ventas por cuenta. En la web se cobró una venta de Bs 225 (2 Coquetas, 1 Hawaiana y 1 slice) y el resumen mostró Dueño Bs 300 y Empleado Uno Bs 150, en PC y celular.
- Publicado el 28 dic 2026: `ci` y `carnet_subido` agregadas a `usuarios` en la base D1 de producción, Worker `forno-urbano-api` desplegado y Pages en https://fornourbano.pages.dev (despliegue `47dc4523`).

### Ingresos manuales, pronóstico SARIMAX y despliegue automático (hecho, 28 dic 2026)
- Gestión > Ingresos: el dueño anota ingresos que no son pedidos (adelantos, devoluciones, etc.) con descripción, monto y fecha; se pueden corregir y borrar. Se suman a las ganancias (`ingresos` en `GET /api/admin/gestion`).
- El pronóstico dejó de ser tendencia + día de la semana: ahora es una regresión SARIMAX con tendencia, estacionalidad semanal, término autorregresivo AR(1) y los egresos como variable externa (mínimos cuadrados).
- `.github/workflows/deploy.yml`: despliega el Worker y la app en cada push a `main` usando los secretos `CLOUDFLARE_API_TOKEN` y `CLOUDFLARE_ACCOUNT_ID` del repositorio. El token queda centralizado ahí y no en el código.
- Probado con la API local 8789: alta, edición, borrado y total en ganancias (120 → neto 570). El resumen mostró la línea "Ingresos manuales" y el pronóstico siguió generando los 7 días.
- Publicado: tabla `ingresos` en la base D1 de producción, Worker `f2324f7d` y Pages `d7a0a46e`. Código en GitHub (`main`).

### Pedido en pasos (hecho, 29 dic 2026)
- El popup "Tu pedido" ahora tiene 3 pasos: (1) Tu pedido, (2) Entrega, (3) Pago y confirmar. Arriba hay una barra de progreso con el nombre de cada paso.
- En el paso de entrega se valida el nombre, el teléfono y la dirección antes de continuar. "Volver" regresa al paso anterior.
- La personalización de cada pizza (porciones con modelo 3D partido y aditamentos) sigue al agregar la pizza al carrito.
- `flutter analyze lib` sin errores y `flutter build web --release` correcto. No se pudo abrir el popup con el navegador sin pantalla (el botón "Continuar" no respondió a los clics automáticos, igual que en la versión anterior). Falta revisarlo en un navegador normal.

### Sedes con mapa y horario (hecho, 29 dic 2026)
- Nueva tabla `sedes`: el dueño crea, edita y borra una o más sedes. Cada sede tiene nombre, dirección, horario y un punto en el mapa de Sucre.
- Panel del local > pestaña "Sedes": lista las sedes con su dirección y horario, y abre el editor con mapa, campo de horario y botón de activa/inactiva.
- `GET /api/sedes` es público (solo activas). El resto (`/api/admin/sedes`) es solo del dueño.
- El cliente ya podía crear y editar sus ubicaciones con mapa (Mis ubicaciones).
- Probado con la API local 8789: crear sin sesión (401), como cliente (403), como dueño (201), listar público, editar y borrar. Captura del editor con mapa y de la pestaña Sedes correcta. `flutter analyze` y `cargo check` sin errores.
- Publicado: tabla `sedes` en D1, Worker `61fe1209` y Pages `ef47217d`.

### Selector de sede en el recojo (hecho, 29 dic 2026)
- En el paso "Entrega" del pedido, si el cliente elige Recojo, ve las sedes activas como opciones y la dirección/horario de la elegida.
- La sede elegida se guarda en la dirección del pedido de recojo (ej. "Sucursal Centro · Av. Hernando Siles 100").
- La sección "NUESTRAS SEDES" del negocio se vio en captura con la sede de prueba.
- Probado con API local: pedido de recojo con la dirección de la sede (201).
- Publicado: Pages `8bd16ad3` (Worker sin cambios en este paso).
