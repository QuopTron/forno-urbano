// Prueba de humo de la API de Forno Urbano.
// Uso: ADMIN_PASS=tu_clave node scripts/smoke-test.mjs [url-api]
// Contra un Worker local (wrangler dev) o el desplegado.
// Limpia sola los datos de prueba (pedido, usuarios, producto, QR y nota).

const BASE = (process.argv[2] || process.env.API_URL || "https://forno-urbano-api.guttural-engineer.workers.dev").replace(/\/$/, "");
const ADMIN_USER = process.env.ADMIN_USER || "admin";
const ADMIN_PASS = process.env.ADMIN_PASS || "";
if (!ADMIN_PASS) {
  console.error("Falta la contraseña del dueño. Corre: ADMIN_PASS=tu_clave node scripts/smoke-test.mjs");
  process.exit(1);
}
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
  const totalProductos = menu.data.productos?.length;
  check("menu con productos y promo slice", menu.status === 200 && totalProductos >= 6 && menu.data.promociones?.length >= 1, `${totalProductos} productos`);
  const precioDe = (id) => menu.data.productos?.find((p) => p.id === id)?.precio ?? 0;
  const totalEsperado = precioDe("coqueta") + precioDe("atrevida");

  const cfgInicial = await api("/api/config");
  const notaInicial = cfgInicial.data.pago_nota ?? "";

  // Las cuentas y los pedidos piden sesión
  const sinSesion = await api("/api/orders", {
    method: "POST",
    body: { items: [{ id: "coqueta", cantidad: 1 }], nombre: "Cliente Prueba", telefono: "70000000", metodo: "recojo" },
  });
  check("pedir sin sesión da 401", sinSesion.status === 401);

  const sufijo = Date.now().toString(36).slice(-4);
  const usuarioCliente = `cli_${sufijo}`;
  const passCliente = "cliente123";

  const registro = await api("/api/auth/register", {
    method: "POST",
    body: { nombre: "Cliente Prueba", usuario: usuarioCliente, password: passCliente, telefono: "70000000" },
  });
  check("registro de cliente", registro.status === 201 && !!registro.data.token && registro.data.usuario?.es_cliente === true);
  const tokenCliente = registro.data.token;
  const idCliente = registro.data.usuario?.id;
  if (!tokenCliente) process.exit(1);

  const regDup = await api("/api/auth/register", {
    method: "POST",
    body: { nombre: "Otro", usuario: usuarioCliente, password: passCliente },
  });
  check("registro duplicado da 409", regDup.status === 409);

  const perfil = await api("/api/auth/me", { method: "PATCH", token: tokenCliente, body: { nombre: "Cliente Editado", telefono: "71111111" } });
  check("cliente edita su perfil", perfil.status === 200 && perfil.data.usuario?.nombre === "Cliente Editado" && perfil.data.usuario?.telefono === "71111111");

  const loginCliente = await api("/api/auth/login", { method: "POST", body: { usuario: usuarioCliente, password: passCliente } });
  check("login del cliente", loginCliente.status === 200 && !!loginCliente.data.token);

  const login = await api("/api/auth/login", { method: "POST", body: { usuario: ADMIN_USER, password: ADMIN_PASS } });
  check("login del dueño", login.status === 200 && !!login.data.token, login.status === 200 ? login.data.usuario?.rol : JSON.stringify(login.data));
  const token = login.data.token;
  if (!token) {
    console.error("No se pudo entrar como dueño. Revisa ADMIN_PASS.");
    process.exit(1);
  }

  const loginMal = await api("/api/auth/login", { method: "POST", body: { usuario: ADMIN_USER, password: "incorrecta" } });
  check("login con clave incorrecta da 401", loginMal.status === 401);

  const me = await api("/api/auth/me", { token });
  check("me devuelve 5 acciones", me.status === 200 && me.data.acciones?.length === 5, `${me.data.acciones?.length}`);

  const sinAuth = await api("/api/admin/orders");
  check("admin sin token da 401", sinAuth.status === 401);

  // Pedido del cliente
  const pedido = await api("/api/orders", {
    method: "POST",
    token: tokenCliente,
    body: {
      items: [{ id: "coqueta", cantidad: 1 }, { id: "atrevida", cantidad: 1 }],
      nombre: "Cliente Prueba",
      telefono: "70000000",
      metodo: "delivery",
      direccion: "Av. Prueba 123",
      notas: "Prueba automatica",
    },
  });
  check("cliente crea pedido", pedido.status === 201 && totalEsperado > 0 && pedido.data.pedido?.total === totalEsperado, `total=${pedido.data.pedido?.total} esperado=${totalEsperado} estado=${pedido.data.pedido?.estado}`);
  const codigo = pedido.data.pedido?.codigo;
  if (!codigo) process.exit(1);

  const pedidoSinDir = await api("/api/orders", {
    method: "POST",
    token: tokenCliente,
    body: { items: [{ id: "coqueta", cantidad: 1 }], nombre: "X", telefono: "70000000", metodo: "delivery" },
  });
  check("delivery sin dirección da 400", pedidoSinDir.status === 400);

  const desconocido = await api("/api/orders", {
    method: "POST",
    token: tokenCliente,
    body: { items: [{ id: "no-existe", cantidad: 1 }], nombre: "Cliente", telefono: "70000000", metodo: "recojo" },
  });
  check("producto desconocido da 400", desconocido.status === 400);

  const mis = await api("/api/mis-pedidos", { token: tokenCliente });
  check("mis pedidos lista el pedido", mis.status === 200 && mis.data.pedidos?.some((p) => p.codigo === codigo));

  // Otro cliente no puede ver ni tocar el pedido
  const usuarioOtro = `otro_${sufijo}`;
  const regOtro = await api("/api/auth/register", { method: "POST", body: { nombre: "Otro Cliente", usuario: usuarioOtro, password: "otro1234" } });
  const tokenOtro = regOtro.data.token;
  const verAjeno = await api(`/api/orders/${codigo}`, { token: tokenOtro });
  check("otro cliente no ve el pedido (403)", verAjeno.status === 403);
  const compAjeno = await api(`/api/orders/${codigo}/comprobante`, { method: "POST", token: tokenOtro, body: { imagen: PNG } });
  check("otro cliente no sube comprobante (403)", compAjeno.status === 403);

  // Comprobante
  const comp = await api(`/api/orders/${codigo}/comprobante`, { method: "POST", token: tokenCliente, body: { imagen: PNG } });
  check("subir comprobante", comp.status === 200 && comp.data.pedido?.pago_estado === "en_revision", `estado=${comp.data.pedido?.estado}`);

  const track = await api(`/api/orders/${codigo}`, { token: tokenCliente });
  check("seguimiento del cliente", track.status === 200 && track.data.pedido?.estado === "pago_en_revision");

  const trackSin = await api(`/api/orders/${codigo}`);
  check("seguimiento sin sesión da 401", trackSin.status === 401);

  // Admin: ver pedidos, comprobante, editar, confirmar, avanzar y borrar
  const lista = await api("/api/admin/orders", { token });
  check("admin lista pedidos", lista.status === 200 && lista.data.pedidos?.some((p) => p.codigo === codigo));

  const img = await api(`/api/admin/orders/${codigo}/comprobante`, { token });
  check("admin ve comprobante", img.status === 200 && img.type.startsWith("image/") && img.data.byteLength > 0);

  const compSinAuth = await api(`/api/admin/orders/${codigo}/comprobante`);
  check("comprobante sin token da 401", compSinAuth.status === 401);

  const editarPedido = await api(`/api/admin/orders/${codigo}`, {
    method: "PATCH",
    token,
    body: { nombre: "Cliente Editado 2", telefono: "72222222", direccion: "Calle Nueva 456", notas: "Nota editada" },
  });
  check("dueño edita datos del pedido", editarPedido.status === 200 && editarPedido.data.pedido?.nombre === "Cliente Editado 2" && editarPedido.data.pedido?.direccion === "Calle Nueva 456");

  const confirmar = await api(`/api/admin/orders/${codigo}`, { method: "PATCH", body: { pago_estado: "confirmado" }, token });
  check("dueño confirma pago", confirmar.status === 200 && confirmar.data.pedido?.pago_estado === "confirmado" && confirmar.data.pedido?.estado === "confirmado");

  const avanzar = await api(`/api/admin/orders/${codigo}`, { method: "PATCH", body: { estado: "en_camino" }, token });
  check("dueño cambia estado a en_camino", avanzar.status === 200 && avanzar.data.pedido?.estado === "en_camino");

  const borrarPedido = await api(`/api/admin/orders/${codigo}`, { method: "DELETE", token });
  check("dueño borra pedido", borrarPedido.status === 200 && borrarPedido.data.ok === true);
  const yaNo = await api(`/api/orders/${codigo}`, { token });
  check("pedido borrado da 404", yaNo.status === 404);

  // Productos: CRUD
  const nuevoProd = await api("/api/admin/products", {
    method: "POST",
    token,
    body: { nombre: "Pizza Prueba " + sufijo, categoria: "pizzas", ingredientes: ["Queso", "Prueba"], precio: 55, destacado: true, imagen: PNG },
  });
  check("dueño crea producto con imagen", nuevoProd.status === 201 && nuevoProd.data.producto?.precio === 55 && nuevoProd.data.producto?.destacado === true);
  const idProd = nuevoProd.data.producto?.id;

  const prodImg = await api(`/api/productos/${idProd}/imagen`);
  check("imagen del producto se sirve", prodImg.status === 200 && prodImg.type.startsWith("image/"));

  const menu2 = await api("/api/menu");
  check("menú incluye el producto nuevo", menu2.status === 200 && menu2.data.productos?.some((p) => p.id === idProd));

  const patchProd = await api(`/api/admin/products/${idProd}`, {
    method: "PATCH",
    token,
    body: { nombre: "Pizza Prueba Editada", precio: 65, ingredientes: ["Queso"], categoria: "slice" },
  });
  check("dueño edita producto", patchProd.status === 200 && patchProd.data.producto?.precio === 65 && patchProd.data.producto?.categoria === "slice");

  const menu3 = await api("/api/menu");
  check("promo slice sale del producto editado", menu3.data.promociones?.some((p) => p.id === idProd));

  const pedidoProd = await api("/api/orders", {
    method: "POST",
    token: tokenCliente,
    body: { items: [{ id: idProd, cantidad: 2 }], nombre: "Cliente", telefono: "70000000", metodo: "recojo" },
  });
  check("precio editado se usa al pedir", pedidoProd.status === 201 && pedidoProd.data.pedido?.total === 130);
  if (pedidoProd.data.pedido?.codigo) {
    await api(`/api/admin/orders/${pedidoProd.data.pedido.codigo}`, { method: "DELETE", token });
  }

  const borrarProd = await api(`/api/admin/products/${idProd}`, { method: "DELETE", token });
  check("dueño borra producto", borrarProd.status === 200 && borrarProd.data.ok === true);
  const prodImg2 = await api(`/api/productos/${idProd}/imagen`);
  check("imagen del producto borrado da 404", prodImg2.status === 404);

  // Usuarios y permisos
  const usuarios = await api("/api/admin/users", { token });
  check("dueño lista usuarios", usuarios.status === 200 && usuarios.data.usuarios?.length >= 1);

  const nuevoUsuario = `caja_${sufijo}`;
  const crear = await api("/api/admin/users", {
    method: "POST",
    token,
    body: { nombre: "Caja Prueba", usuario: nuevoUsuario, password: "caja123", permisos: ["pedidos.ver", "pagos.confirmar"] },
  });
  check("dueño crea usuario empleado", crear.status === 201 && crear.data.usuario?.permisos?.length === 2);
  const nuevoId = crear.data.usuario?.id;

  const crearCliente = await api("/api/admin/users", {
    method: "POST",
    token,
    body: { nombre: "Cliente Creado", usuario: `cre_${sufijo}`, password: "clave123", rol: "cliente", telefono: "73333333" },
  });
  check("dueño crea cliente", crearCliente.status === 201 && crearCliente.data.usuario?.es_cliente === true && crearCliente.data.usuario?.telefono === "73333333");
  const idClienteCreado = crearCliente.data.usuario?.id;

  const editarCliente = await api(`/api/admin/users/${idClienteCreado}`, {
    method: "PATCH",
    token,
    body: { nombre: "Cliente Creado 2", activo: false, telefono: "74444444" },
  });
  check("dueño edita cliente", editarCliente.status === 200 && editarCliente.data.usuario?.nombre === "Cliente Creado 2" && editarCliente.data.usuario?.activo === false);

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

  const cajaProd = await api("/api/admin/products", { method: "POST", token: tokenCaja, body: { nombre: "No", precio: 1, ingredientes: [] } });
  check("empleado sin productos.gestionar no crea productos (403)", cajaProd.status === 403);

  // QR y ajustes
  const qr = await api("/api/admin/qr", { method: "POST", token, body: { imagen: PNG } });
  check("dueño sube QR", qr.status === 200 && qr.data.ok === true);
  const qrGet = await api("/api/qr");
  check("QR público se sirve", qrGet.status === 200 && qrGet.type.startsWith("image/"));
  const cfg = await api("/api/config");
  check("config dice qr_disponible", cfg.status === 200 && cfg.data.qr_disponible === true);

  const quitarQr = await api("/api/admin/qr", { method: "DELETE", token });
  check("dueño quita el QR", quitarQr.status === 200 && quitarQr.data.qr_disponible === false);
  const qrGet2 = await api("/api/qr");
  check("QR quitado da 404", qrGet2.status === 404);
  const cfg2 = await api("/api/config");
  check("config dice qr_disponible=false", cfg2.status === 200 && cfg2.data.qr_disponible === false);

  const ajustes = await api("/api/admin/settings", { method: "PUT", token, body: { pago_nota: "Pago de prueba: escanea el QR." } });
  check("dueño guarda nota de pago", ajustes.status === 200 && ajustes.data.pago_nota?.includes("Pago de prueba"));
  await api("/api/admin/settings", { method: "PUT", token, body: { pago_nota: notaInicial } });

  // Limpieza
  if (nuevoId) {
    const borrar = await api(`/api/admin/users/${nuevoId}`, { method: "DELETE", token });
    check("dueño borra empleado de prueba", borrar.status === 200);
  }
  if (idClienteCreado) {
    const borrar = await api(`/api/admin/users/${idClienteCreado}`, { method: "DELETE", token });
    check("dueño borra cliente de prueba", borrar.status === 200);
  }
  if (idCliente) {
    const borrar = await api(`/api/admin/users/${idCliente}`, { method: "DELETE", token });
    check("dueño borra cliente registrado de prueba", borrar.status === 200);
  }
  if (regOtro.data.usuario?.id) {
    const borrar = await api(`/api/admin/users/${regOtro.data.usuario.id}`, { method: "DELETE", token });
    check("dueño borra otro cliente de prueba", borrar.status === 200);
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
