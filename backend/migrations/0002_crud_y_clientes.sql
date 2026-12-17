-- Cuentas de cliente, catálogo editable y pedidos ligados a su dueño

ALTER TABLE usuarios ADD COLUMN telefono TEXT;
ALTER TABLE pedidos ADD COLUMN usuario_id INTEGER;

CREATE TABLE IF NOT EXISTS productos (
  id TEXT PRIMARY KEY,
  nombre TEXT NOT NULL,
  categoria TEXT NOT NULL DEFAULT 'pizzas',
  ingredientes TEXT NOT NULL DEFAULT '[]',
  precio INTEGER NOT NULL,
  imagen TEXT NOT NULL DEFAULT '',
  destacado INTEGER NOT NULL DEFAULT 0,
  revisar INTEGER NOT NULL DEFAULT 0,
  orden INTEGER NOT NULL DEFAULT 0,
  creado_en TEXT NOT NULL DEFAULT (datetime('now')),
  actualizado_en TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE INDEX IF NOT EXISTS idx_pedidos_usuario ON pedidos (usuario_id);
CREATE INDEX IF NOT EXISTS idx_productos_orden ON productos (orden);
