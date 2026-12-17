-- LAB 4.2 Optimización de consultas (PostgreSQL) - 50,000 registros (>10,000)
\c bdventas
\timing on
\echo '=== ANTES 1: búsqueda por estado + cliente (sin índice) ==='
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM ventas WHERE estado='Pagada' AND idcliente=101;

\echo '=== ANTES 2: filtro de fecha con función sobre la columna + SELECT * ==='
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM ventas
WHERE EXTRACT(YEAR FROM fecha_venta)=2025 AND EXTRACT(MONTH FROM fecha_venta)=3;

\echo '=== REESCRITURA: rango de fechas + proyección de columnas necesarias ==='
EXPLAIN (ANALYZE, BUFFERS) SELECT id, idcliente, importe FROM ventas
WHERE fecha_venta >= DATE '2025-03-01' AND fecha_venta < DATE '2025-04-01';

\echo '=== ESTADÍSTICAS: ANALYZE y verificación ==='
ANALYZE ventas;
SELECT relname, n_live_tup, last_analyze, last_autoanalyze FROM pg_stat_user_tables WHERE relname='ventas';

\echo '=== DESPUÉS: mismo plan con estadísticas actualizadas ==='
EXPLAIN (ANALYZE, BUFFERS) SELECT id, idcliente, importe FROM ventas
WHERE fecha_venta >= DATE '2025-03-01' AND fecha_venta < DATE '2025-04-01';

\echo '=== Paginación por clave (grandes volúmenes) ==='
EXPLAIN (ANALYZE) SELECT id, fecha_venta, importe FROM ventas WHERE id > 1000 ORDER BY id LIMIT 100;

\echo '=== Consultas activas (identificar costosas) ==='
SELECT pid, now()-query_start AS duracion, state, left(query,60) AS query
FROM pg_stat_activity WHERE state <> 'idle' ORDER BY duracion DESC;
