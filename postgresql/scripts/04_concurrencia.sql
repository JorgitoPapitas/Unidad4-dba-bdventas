-- LAB 4.5 Concurrencia controlada (PostgreSQL)
-- NO se ejecuta con \i: abre DOS terminales, cada una con:
--   docker exec -it <contenedor> psql -U postgres -d bdventas
-- Sigue el orden. Toma capturas con las dos ventanas visibles.

-- ===== PARTE A: BLOQUEO DE FILA =====
-- [SESIÓN 1]
BEGIN;
UPDATE ventas SET importe = importe + 1 WHERE id = 1;
-- (NO hagas COMMIT todavía)

-- [SESIÓN 2]
UPDATE ventas SET importe = importe + 1 WHERE id = 1;
-- se queda "colgada" esperando = bloqueo

-- [SESIÓN 1] (consulta desde la misma sesión 1, aún en transacción)
SELECT pid, wait_event_type, wait_event, state, left(query,50) AS query
FROM pg_stat_activity WHERE wait_event_type='Lock';
-- CAPTURA: sesión 2 esperando + resultado de pg_stat_activity

-- [SESIÓN 1]
COMMIT;      -- la sesión 2 termina el UPDATE al instante
-- [SESIÓN 2]
SELECT id, importe FROM ventas WHERE id=1;   -- verifica +2 en total

-- ===== PARTE B: DEADLOCK (solo laboratorio) =====
-- [SESIÓN 1]
BEGIN;
UPDATE ventas SET importe = importe + 1 WHERE id = 1;
-- [SESIÓN 2]
BEGIN;
UPDATE ventas SET importe = importe + 1 WHERE id = 2;
-- [SESIÓN 1]
UPDATE ventas SET importe = importe + 1 WHERE id = 2;   -- espera
-- [SESIÓN 2]
UPDATE ventas SET importe = importe + 1 WHERE id = 1;   -- ERROR: deadlock detected
-- CAPTURA del mensaje de error. PostgreSQL aborta una de las dos transacciones.
-- [AMBAS SESIONES]
ROLLBACK;

-- ===== PARTE C (opcional): aislamiento REPEATABLE READ =====
-- [SESIÓN 1]
BEGIN ISOLATION LEVEL REPEATABLE READ;
SELECT importe FROM ventas WHERE id=3;
-- [SESIÓN 2]
UPDATE ventas SET importe = importe + 100 WHERE id=3;
-- [SESIÓN 1]
SELECT importe FROM ventas WHERE id=3;   -- mismo valor (lectura repetible)
COMMIT;
SELECT importe FROM ventas WHERE id=3;   -- ahora ya ve el cambio
