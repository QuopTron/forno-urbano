-- Fase 6: gestión del negocio (egresos por grupo y caja con arqueos)

CREATE TABLE IF NOT EXISTS egresos (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  grupo TEXT NOT NULL,                -- insumos | personal | servicios | delivery | otros
  descripcion TEXT NOT NULL,
  monto INTEGER NOT NULL,             -- bolivianos enteros
  fecha TEXT NOT NULL,                -- YYYY-MM-DD (hora local de Bolivia)
  creado_en TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE INDEX IF NOT EXISTS idx_egresos_fecha ON egresos (fecha);

CREATE TABLE IF NOT EXISTS caja_sesiones (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  abierta_por INTEGER,
  abierta_en TEXT NOT NULL DEFAULT (datetime('now')),
  monto_inicial INTEGER NOT NULL DEFAULT 0,
  cerrada_por INTEGER,
  cerrada_en TEXT,
  monto_esperado INTEGER,
  monto_contado INTEGER,
  diferencia INTEGER,
  nota TEXT
);

-- Momento en que se confirmó el pago del pedido (UTC): lo usa el efectivo de la caja.
ALTER TABLE pedidos ADD COLUMN pago_confirmado_en TEXT;
