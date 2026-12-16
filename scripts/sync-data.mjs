// Copia data/menu.json a web/data/menu.json para que la web y la app lean la misma fuente.
import { mkdirSync, copyFileSync } from "node:fs";
import { dirname, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const root = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const dest = resolve(root, "web", "data", "menu.json");
mkdirSync(dirname(dest), { recursive: true });
copyFileSync(resolve(root, "data", "menu.json"), dest);
console.log("Menu sincronizado ->", dest);
