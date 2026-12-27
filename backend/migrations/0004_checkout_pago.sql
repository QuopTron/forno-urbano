-- Fase 4: checkout y pago (QR o efectivo, envío y recojo con anticipación)

ALTER TABLE pedidos ADD COLUMN pago_metodo TEXT NOT NULL DEFAULT 'qr'; -- qr | efectivo
ALTER TABLE pedidos ADD COLUMN envio INTEGER NOT NULL DEFAULT 0;       -- precio de envío cobrado
ALTER TABLE pedidos ADD COLUMN paga_con INTEGER;                       -- efectivo: con cuánto paga (NULL = exacto)
ALTER TABLE pedidos ADD COLUMN recojo_hora TEXT;                       -- recojo: hora acordada "HH:MM"
