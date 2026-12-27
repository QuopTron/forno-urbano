-- Fase 7: reportes de errores de la app (los revisa root)

CREATE TABLE IF NOT EXISTS reportes_errores (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  usuario_id INTEGER,                 -- quién reportó (puede quedar null si se borra)
  autor TEXT NOT NULL DEFAULT '',     -- nombre de quien reportó
  rol TEXT NOT NULL DEFAULT '',       -- rol al momento de reportar
  mensaje TEXT NOT NULL,              -- qué pasó
  pantalla TEXT NOT NULL DEFAULT '',  -- dónde ocurrió (ej. Panel del local)
  version TEXT NOT NULL DEFAULT '',   -- versión de la app (opcional)
  estado TEXT NOT NULL DEFAULT 'nuevo', -- nuevo | revisando | resuelto
  nota TEXT,                          -- respuesta o nota de root
  creado_en TEXT NOT NULL DEFAULT (datetime('now')),
  resuelto_en TEXT                    -- cuándo se marcó como resuelto
);

CREATE INDEX IF NOT EXISTS idx_reportes_estado ON reportes_errores (estado);
