-- Ingresos manuales del dueño (no pedidos): adelantos, devoluciones, etc.
CREATE TABLE IF NOT EXISTS ingresos (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  descripcion TEXT NOT NULL,
  monto INTEGER NOT NULL,
  fecha TEXT NOT NULL,
  creado_en TEXT NOT NULL DEFAULT (datetime('now'))
);