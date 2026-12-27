-- Correo de usuarios y ubicaciones guardadas del cliente (1 a 3 por usuario)

ALTER TABLE usuarios ADD COLUMN email TEXT;

CREATE UNIQUE INDEX IF NOT EXISTS idx_usuarios_email ON usuarios (email);

CREATE TABLE IF NOT EXISTS ubicaciones (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  usuario_id INTEGER NOT NULL,
  etiqueta TEXT NOT NULL DEFAULT 'otro',   -- casa | oficina | otro
  nombre TEXT NOT NULL,
  direccion TEXT NOT NULL DEFAULT '',
  lat REAL,
  lng REAL,
  creado_en TEXT NOT NULL DEFAULT (datetime('now')),
  actualizado_en TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE INDEX IF NOT EXISTS idx_ubicaciones_usuario ON ubicaciones (usuario_id);
