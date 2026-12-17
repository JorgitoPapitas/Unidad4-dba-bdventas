-- LAB 4.1 Diagnóstico inicial (PostgreSQL)
\c bdventas
\timing on
\echo '=== 1. Plan de la consulta por cliente (SIN índice) ==='
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM ventas WHERE idcliente = 101;

\echo '=== 2. Throughput: contadores acumulados ==='
SELECT datname, numbackends, xact_commit, xact_rollback, tup_inserted, tup_updated, tup_deleted
FROM pg_stat_database WHERE datname = current_database();

\echo '=== 3. Sesiones activas y esperas ==='
SELECT pid, usename, state, wait_event_type, wait_event, left(query,60) AS query
FROM pg_stat_activity WHERE datname = current_database();

\echo '=== 4. Conexiones vs máximo, tamaño, memoria ==='
SELECT count(*) AS conexiones_actuales FROM pg_stat_activity;
SHOW max_connections;
SHOW shared_buffers;
SELECT pg_size_pretty(pg_database_size(current_database())) AS tam_base,
       pg_size_pretty(pg_total_relation_size('ventas')) AS tam_tabla_ventas;
