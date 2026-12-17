// Valida data/menu.json (fuente de verdad del menú).
// El backend Rust lo embebe al compilar (include_str!), así que después de
// cambiar precios o productos hay que reconstruir y desplegar el Worker.
import { readFileSync } from "node:fs";
import { dirname, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const root = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const file = resolve(root, "data", "menu.json");

let menu;
try {
  menu = JSON.parse(readFileSync(file, "utf8"));
} catch (e) {
  console.error("data/menu.json no es JSON válido:", e.message);
  process.exit(1);
}

const productos = menu.productos || [];
if (!productos.length) {
  console.error("data/menu.json no tiene productos.");
  process.exit(1);
}
const ids = new Set();
for (const p of productos) {
  if (!p.id || !p.nombre || typeof p.precio !== "number") {
    console.error("Producto inválido (necesita id, nombre y precio):", JSON.stringify(p));
    process.exit(1);
  }
  if (ids.has(p.id)) {
    console.error("Producto repetido:", p.id);
    process.exit(1);
  }
  ids.add(p.id);
}
console.log(`Menú válido: ${productos.length} productos -> ${productos.map((p) => p.id).join(", ")}`);
console.log("Recuerda: cd backend && worker-build --release && npx wrangler deploy");
