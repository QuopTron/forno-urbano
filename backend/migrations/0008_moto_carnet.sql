-- Fase 8: registro del motociclista con su carnet de identidad.
-- El dueño escribe el número de CI y sube la foto del carnet al registrarlo.
ALTER TABLE usuarios ADD COLUMN ci TEXT NOT NULL DEFAULT '';              -- número de carnet
ALTER TABLE usuarios ADD COLUMN carnet_subido INTEGER NOT NULL DEFAULT 0; -- 1 si hay foto en KV
