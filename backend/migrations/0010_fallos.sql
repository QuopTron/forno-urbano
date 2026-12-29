CREATE TABLE IF NOT EXISTS errores (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  ruta TEXT NOT NULL,
  metodo TEXT NOT NULL,
  mensaje TEXT NOT NULL,
  creado_en TEXT DEFAULT (datetime('now'))
);
CREATE INDEX IF NOT EXISTS idx_errores_creado ON errores(creado_en);