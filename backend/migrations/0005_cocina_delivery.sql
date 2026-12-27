-- Fase 5: cocina y delivery (motociclista asignado, su avance y su precio)

ALTER TABLE pedidos ADD COLUMN moto_id INTEGER;                        -- usuario del motociclista asignado
ALTER TABLE pedidos ADD COLUMN moto_estado TEXT NOT NULL DEFAULT '';   -- asignado | salio | llego | entrego
ALTER TABLE pedidos ADD COLUMN moto_precio INTEGER;                    -- precio de delivery que pone el motociclista
