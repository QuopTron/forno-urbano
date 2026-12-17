// Prueba de humo de la API de Forno Urbano.
// Uso: node scripts/smoke-test.mjs [url-api]
// Contra un Worker local (wrangler dev) o el desplegado.

const BASE = (process.argv[2] || process.env.API_URL || "https://forno-urbano-api.guttural-engineer.workers.dev").replace(/\/$/, "");
const ADMIN_USER = process.env.ADMIN_USER || "admin";
const ADMIN_PASS = process.env.ADMIN_PASS || "forno2026";
const PNG =
  "data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==";

let fallos = 0;
function check(nombre, cond, extra = "") {
  console.log(`${cond ? "OK  " : "FAIL"} ${nombre}${extra ? " -> " + extra : ""}`);
  if (!cond) fallos++;
}

async function api(path, { method = "GET", body, token } = {}) {
  const headers = {};
  if (body) headers["Content-Type"] = "application/json";
  if (token) headers["Authorization"] = `Bearer ${token}`;
  const res = await fetch(BASE + path, {
    method,
    headers,
    body: body ? JSON.stringify(body) : undefined,
  });
  const type = res.headers.get("content-type") || "";
  const data = type.includes("json") ? await res.json() : await res.arrayBuffer();
  return { status: res.status, data, type };
}

async function main() {
  console.log("API:", BASE);

  const health = await api("/api/health");
  check("health", health.status === 200 && health.data.ok === true);

  const menu = await api("/api/menu");
  check("menu tiene 8 productos (7 pizzas + slice)", menu.status === 200 && menu.data.productos?.length === 8);

  const login = await api("/api/auth/login", { method: "POST", body: { usuario: ADMIN_USER, password: ADMIN_PASS } });
  check("login del dueño", login.status === 200 && !!login.data.token, login.status === 200 ? login.data.usuario?.rol : JSON.stringify(login.data));
  const token = login.data.token;
  if (!token) process.exit(1);

  const loginMal = await api("/api/auth/login", { method: "POST", body: { usuario: ADMIN_USER, password: "incorrecta" } });
  check("login con clave incorrecta da 401", loginMal.status === 401);

  const me = await api("/api/auth/me", { token });
  check("me devuelve acciones", me.status === 200 && Array.isArray(me.data.acciones) && me.data.acciones.length === 4);

  const sinAuth = await api("/api/admin/orders");
  check("admin sin token da 401", sinAuth.status === 401);

  // Pedido de prueba
  const pedido = await api("/api/orders", {
    method: "POST",
    body: {
      items: [{ id: "coqueta", cantidad: 1 }, { id: "atrevida", cantidad: 1 }],
      nombre: "Cliente Prueba",
      telefono: "70000000",
      metodo: "delivery",
      direccion: "Av. Prueba 123",
      notas: "Prueba automatica",
    },
  });
  check("crear pedido", pedido.status === 201 && pedido.data.pedido?.total === 145, `total=${pedido.data.pedido?.total} estado=${pedido.data.pedido?.estado}`);
  const codigo = pedido.data.pedido?.codigo;
  if (!codigo) process.exit(1);

  const pedidoSinDir = await api("/api/orders", {
    method: "POST",
    body: { items: [{ id: "coqueta", cantidad: 1 }], nombre: "X", telefono: "70000000", metodo: "delivery" },
  });
  check("delivery sin dirección da 400", pedidoSinDir.status === 400);

  const desconocido = await api("/api/orders", {
    method: "POST",
    body: { items: [{ id: "no-existe", cantidad: 1 }], nombre: "Cliente", telefono: "70000000", metodo: "recojo" },
  });
  check("producto desconocido da 400", desconocido.status === 400);

  // Comprobante
  const comp = await api(`/api/orders/${codigo}/comprobante`, { method: "POST", body: { imagen: PNG } });
  check("subir comprobante", comp.status === 200 && comp.data.pedido?.pago_estado === "en_revision", `estado=${comp.data.pedido?.estado}`);

  const track = await api(`/api/orders/${codigo}`);
  check("seguimiento público", track.status === 200 && track.data.pedido?.estado === "pago_en_revision");

  // Admin: ver pedidos y comprobante
  const lista = await api("/api/admin/orders", { token });
  check("admin lista pedidos", lista.status === 200 && lista.data.pedidos?.some((p) => p.codigo === codigo));

  const img = await api(`/api/admin/orders/${codigo}/comprobante`, { token });
  check("admin ve comprobante", img.status === 200 && img.type.startsWith("image/") && img.data.byteLength > 0);

  const compSinAuth = await api(`/api/admin/orders/${codigo}/comprobante`);
  check("comprobante sin token da 401", compSinAuth.status === 401);

  // Confirmar pago
  const confirmar = await api(`/api/admin/orders/${codigo}`, { method: "PATCH", body: { pago_estado: "confirmado" }, token });
  check("dueño confirma pago", confirmar.status === 200 && confirmar.data.pedido?.pago_estado === "confirmado" && confirmar.data.pedido?.estado === "confirmado");

  const avanzar = await api(`/api/admin/orders/${codigo}`, { method: "PATCH", body: { estado: "en_camino" }, token });
  check("dueño cambia estado a en_camino", avanzar.status === 200 && avanzar.data.pedido?.estado === "en_camino");

  // Usuarios y permisos
  const usuarios = await api("/api/admin/users", { token });
  check("dueño lista usuarios", usuarios.status === 200 && usuarios.data.usuarios?.length >= 1);

  const sufijo = Date.now().toString(36).slice(-4);
  const nuevoUsuario = `caja_${sufijo}`;
  const crear = await api("/api/admin/users", {
    method: "POST",
    token,
    body: { nombre: "Caja Prueba", usuario: nuevoUsuario, password: "caja123", permisos: ["pedidos.ver", "pagos.confirmar"] },
  });
  check("dueño crea usuario", crear.status === 201 && crear.data.usuario?.permisos?.length === 2);
  const nuevoId = crear.data.usuario?.id;

  const dup = await api("/api/admin/users", {
    method: "POST",
    token,
    body: { nombre: "Caja Dup", usuario: nuevoUsuario, password: "caja123", permisos: [] },
  });
  check("usuario duplicado da 409", dup.status === 409);

  const loginCaja = await api("/api/auth/login", { method: "POST", body: { usuario: nuevoUsuario, password: "caja123" } });
  check("login del empleado", loginCaja.status === 200);
  const tokenCaja = loginCaja.data.token;

  const cajaLista = await api("/api/admin/orders", { token: tokenCaja });
  check("empleado con pedidos.ver lista pedidos", cajaLista.status === 200);

  const cajaUsuarios = await api("/api/admin/users", { token: tokenCaja });
  check("empleado no puede gestionar usuarios (403)", cajaUsuarios.status === 403);

  const cajaQR = await api("/api/admin/qr", { method: "POST", token: tokenCaja, body: { imagen: PNG } });
  check("empleado sin qr.gestionar no sube QR (403)", cajaQR.status === 403);

  // QR de prueba (se borra despues con wrangler kv key delete)
  const qr = await api("/api/admin/qr", { method: "POST", token, body: { imagen: PNG } });
  check("dueño sube QR", qr.status === 200 && qr.data.ok === true);
  const qrGet = await api("/api/qr");
  check("QR público se sirve", qrGet.status === 200 && qrGet.type.startsWith("image/"));
  const cfg = await api("/api/config");
  check("config dice qr_disponible", cfg.status === 200 && cfg.data.qr_disponible === true);

  const ajustes = await api("/api/admin/settings", { method: "PUT", token, body: { pago_nota: "Pago de prueba: escanea el QR." } });
  check("dueño guarda nota de pago", ajustes.status === 200 && ajustes.data.pago_nota?.includes("Pago de prueba"));

  // Limpieza: borrar usuario de prueba
  if (nuevoId) {
    const borrar = await api(`/api/admin/users/${nuevoId}`, { method: "DELETE", token });
    check("dueño borra usuario de prueba", borrar.status === 200);
  }

  const propio = await api("/api/admin/users/1", { method: "DELETE", token });
  check("no se puede borrar al dueño", propio.status === 400);

  console.log(fallos === 0 ? "\nTODO OK" : `\n${fallos} FALLOS`);
  process.exit(fallos === 0 ? 0 : 1);
}

main().catch((e) => {
  console.error("Error:", e);
  process.exit(1);
});
