const DEFAULT_WA = "59157884267";

const state = { negocio: null, productos: [], promos: [] };

const $ = (id) => document.getElementById(id);

function waLink(phone, text) {
  return `https://wa.me/${phone}?text=${encodeURIComponent(text)}`;
}

function money(n) {
  return `${n} Bs`;
}

function setAllWa(link) {
  ["wa-top", "wa-hero", "wa-float"].forEach((id) => {
    const el = $(id);
    if (el) el.href = link;
  });
}

function renderMenu(productos, negocio) {
  const grid = $("menu-grid");
  grid.innerHTML = "";
  productos.forEach((p) => {
    const card = document.createElement("article");
    card.className = "card";

    const top = document.createElement("div");
    top.className = "card-top";
    if (p.destacado) {
      const tag = document.createElement("span");
      tag.className = "tag tag-hot";
      tag.textContent = "Favorita";
      top.appendChild(tag);
    }

    const imgWrap = document.createElement("div");
    imgWrap.className = "card-img";
    const img = document.createElement("img");
    img.src = p.imagen;
    img.alt = `Pizza ${p.nombre}`;
    img.loading = "lazy";
    img.decoding = "async";
    img.onerror = () => {
      img.remove();
      const fb = document.createElement("span");
      fb.className = "card-fallback";
      fb.setAttribute("aria-hidden", "true");
      fb.textContent = "🍕";
      imgWrap.appendChild(fb);
    };
    imgWrap.appendChild(img);

    const title = document.createElement("h3");
    title.textContent = p.nombre;

    const ing = document.createElement("p");
    ing.className = "card-ing";
    ing.textContent = p.ingredientes.join(" · ");

    const bottom = document.createElement("div");
    bottom.className = "card-bottom";

    const price = document.createElement("span");
    price.className = "price";
    price.innerHTML = `${money(p.precio).replace("Bs", "<small>Bs.</small>")}`;

    const btn = document.createElement("a");
    btn.className = "btn btn-wa";
    btn.target = "_blank";
    btn.rel = "noopener";
    btn.textContent = "Pedir";
    btn.href = waLink(
      negocio.whatsapp,
      `¡Hola Forno Urbano! Quiero pedir: 1 x ${p.nombre} (${negocio.tamano.diametro_cm} cm) - ${money(p.precio)}.`
    );

    bottom.append(price, btn);
    card.append(top, imgWrap, title, ing, bottom);
    grid.appendChild(card);
  });
}

function renderBusiness(data) {
  const n = data.negocio;
  $("hero-eyebrow").textContent = n.especialidad;
  $("hero-desc").textContent =
    `Pizzas tamaño ${n.tamano.nombre.toLowerCase()} de ${n.tamano.diametro_cm} cm, al horno, para compartir. ` +
    `Delivery a tu puerta y slice a Bs ${data.promociones[0]?.precio ?? 10}.`;
  $("info-dir").textContent = n.direccion;
  $("info-horario").textContent = n.horario;
  $("info-wa").textContent = n.whatsapp_visible;
  $("info-wa").href = waLink(n.whatsapp, "¡Hola Forno Urbano! Quiero hacer un pedido.");
  setAllWa(waLink(n.whatsapp, "¡Hola Forno Urbano! Quiero hacer un pedido."));

  const promo = data.promociones[0];
  if (promo) {
    $("promo-precio").textContent = promo.precio;
    $("promo-nombre").textContent = promo.nombre;
    $("promo-desc").textContent = `${promo.descripcion} ${promo.llamado ?? ""}`.trim();
    $("wa-promo").href = waLink(
      n.whatsapp,
      `¡Hola Forno Urbano! Quiero un ${promo.nombre.toLowerCase()} de Bs ${promo.precio}.`
    );
  }
  updateEstado(n);
  setInterval(() => updateEstado(n), 60000);
}

function updateEstado(n) {
  const el = $("estado");
  if (!el) return;
  const dias = ["Domingo", "Lunes", "Martes", "Miércoles", "Jueves", "Viernes", "Sábado"];
  // Hora Bolivia (UTC-4)
  const now = new Date(Date.now() - 4 * 60 * 60 * 1000);
  const dia = dias[now.getUTCDay()];
  const [h, m] = (n.hora_apertura || "18:30").split(":").map(Number);
  const minutos = now.getUTCHours() * 60 + now.getUTCMinutes();
  const abierto = n.dias.map((d) => d.toLowerCase()).includes(dia.toLowerCase()) && minutos >= h * 60 + m;
  el.className = `estado ${abierto ? "abierto" : "cerrado"}`;
  el.textContent = abierto ? "Abierto ahora · pide por WhatsApp" : `Cerrado ahora · abrimos ${n.horario.toLowerCase()}`;
}

async function init() {
  try {
    const res = await fetch("data/menu.json", { cache: "no-cache" });
    if (!res.ok) throw new Error(`HTTP ${res.status}`);
    const data = await res.json();
    state.negocio = data.negocio;
    state.productos = data.productos;
    state.promos = data.promociones || [];
    renderBusiness(data);
    renderMenu(data.productos, data.negocio);
  } catch (err) {
    console.error("No se pudo cargar el menú:", err);
    $("menu-grid").innerHTML = `<p class="loading">No se pudo cargar el menú. Escríbenos por WhatsApp.</p>`;
    setAllWa(waLink(DEFAULT_WA, "¡Hola Forno Urbano! Quiero hacer un pedido."));
  }
}

if ("serviceWorker" in navigator) {
  window.addEventListener("load", () => {
    navigator.serviceWorker.register("sw.js").catch(() => {});
  });
}

document.addEventListener("DOMContentLoaded", init);
