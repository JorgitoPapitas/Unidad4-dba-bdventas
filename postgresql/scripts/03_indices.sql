-- LAB 4.3 Diseño y evaluación de índices (PostgreSQL)
\c bdventas
\timing on
\echo '=== 1. ANTES (sin índices específicos) ==='
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM ventas WHERE idcliente = 101;
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM ventas
WHERE estado='Pagada' AND fecha_venta >= DATE '2025-03-01' AND fecha_venta < DATE '2025-04-01';

\echo '=== 2. Costo de escritura: 50,000 INSERT en tabla SIN índices extra (ventas_t1) ==='
DROP TABLE IF EXISTS ventas_t1, ventas_t2;
CREATE TABLE ventas_t1 (LIKE ventas INCLUDING ALL);
CREATE TABLE ventas_t2 (LIKE ventas INCLUDING ALL);
INSERT INTO ventas_t1 SELECT * FROM ventas;

\echo '=== 3. Crear índices: simple y compuesto en ventas ==='
CREATE INDEX idx_ventas_cliente ON ventas(idcliente);
CREATE INDEX idx_ventas_estado_fecha ON ventas(estado, fecha_venta);

\echo '=== 4. Costo de escritura: 50,000 INSERT en tabla CON 5 índices (ventas_t2) ==='
CREATE INDEX t2_cliente ON ventas_t2(idcliente);
CREATE INDEX t2_estado_fecha ON ventas_t2(estado, fecha_venta);
CREATE INDEX t2_importe ON ventas_t2(importe);
CREATE INDEX t2_ciudad ON ventas_t2(ciudad);
CREATE INDEX t2_fecha ON ventas_t2(fecha_venta);
INSERT INTO ventas_t2 SELECT * FROM ventas;
-- Compara los "Time:" de los dos INSERT (t1 vs t2)

\echo '=== 5. DESPUÉS (con índices) ==='
ANALYZE ventas;
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM ventas WHERE idcliente = 101;
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM ventas
WHERE estado='Pagada' AND fecha_venta >= DATE '2025-03-01' AND fecha_venta < DATE '2025-04-01';

\echo '=== 6. Función sobre la columna impide usar el índice de fecha ==='
EXPLAIN (ANALYZE) SELECT * FROM ventas WHERE estado='Pagada' AND EXTRACT(MONTH FROM fecha_venta)=3;

\echo '=== 7. Tamaño y uso de índices ==='
SELECT indexname, pg_size_pretty(pg_relation_size(indexname::regclass)) AS tamano
FROM pg_indexes WHERE tablename IN ('ventas','ventas_t2') ORDER BY tablename, indexname;
SELECT pg_size_pretty(pg_relation_size('ventas')) AS tabla, pg_size_pretty(pg_indexes_size('ventas')) AS indices;
SELECT indexrelname, idx_scan FROM pg_stat_user_indexes WHERE relname='ventas';

\echo '=== 8. Limpieza de tablas de prueba ==='
DROP TABLE ventas_t1, ventas_t2;
