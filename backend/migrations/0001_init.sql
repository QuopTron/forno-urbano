-- Esquema inicial de Forno Urbano

CREATE TABLE IF NOT EXISTS usuarios (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  nombre TEXT NOT NULL,
  usuario TEXT NOT NULL UNIQUE,
  pass_hash TEXT NOT NULL,
  rol TEXT NOT NULL DEFAULT 'empleado',
  permisos TEXT NOT NULL DEFAULT '[]',
  activo INTEGER NOT NULL DEFAULT 1,
  creado_en TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS pedidos (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  codigo TEXT NOT NULL UNIQUE,
  nombre TEXT NOT NULL,
  telefono TEXT NOT NULL,
  metodo TEXT NOT NULL,              -- delivery | recojo
  direccion TEXT,
  notas TEXT,
  items TEXT NOT NULL,               -- JSON
  total INTEGER NOT NULL,
  estado TEXT NOT NULL DEFAULT 'esperando_pago',
  pago_estado TEXT NOT NULL DEFAULT 'pendiente',
  creado_en TEXT NOT NULL DEFAULT (datetime('now')),
  actualizado_en TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE INDEX IF NOT EXISTS idx_pedidos_codigo ON pedidos (codigo);
CREATE INDEX IF NOT EXISTS idx_pedidos_estado ON pedidos (estado);

CREATE TABLE IF NOT EXISTS ajustes (
  clave TEXT PRIMARY KEY,
  valor TEXT NOT NULL
);

INSERT OR IGNORE INTO ajustes (clave, valor) VALUES
  ('pago_nota', 'Escanea el QR y paga el total. Luego sube la foto de tu comprobante para que lo confirmemos.');
