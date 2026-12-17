-- LAB 4.6 Tablero y diagnóstico (PostgreSQL)
\c bdventas
\echo '=== Métricas básicas ==='
SELECT pg_size_pretty(pg_database_size(current_database())) AS tam_base;
SELECT count(*) AS conexiones FROM pg_stat_activity WHERE datname=current_database();
SHOW max_connections;
SELECT xact_commit, xact_rollback, tup_returned, tup_fetched, tup_inserted, tup_updated, tup_deleted, deadlocks
FROM pg_stat_database WHERE datname=current_database();
SELECT round(100.0*blks_hit/nullif(blks_hit+blks_read,0),2) AS cache_hit_pct
FROM pg_stat_database WHERE datname=current_database();
SELECT relname, n_live_tup, n_dead_tup, pg_size_pretty(pg_total_relation_size(relid)) AS tam_total
FROM pg_stat_user_tables ORDER BY pg_total_relation_size(relid) DESC;
SELECT pid, state, wait_event_type, now()-query_start AS duracion, left(query,50) AS query
FROM pg_stat_activity WHERE datname=current_database() AND pid<>pg_backend_pid();

\echo '=== Validación/mantenimiento (equivalente a DBCC en PostgreSQL) ==='
VACUUM (VERBOSE, ANALYZE) ventas;

-- ===== SIMULACIÓN DE CONSULTA LENTA (2 terminales) =====
-- [SESIÓN 1]  SELECT pg_sleep(40);
-- [SESIÓN 2]  diagnóstico:
--   SELECT pid, now()-query_start AS duracion, state, wait_event_type, wait_event, query
--   FROM pg_stat_activity WHERE state<>'idle' AND pid<>pg_backend_pid() ORDER BY duracion DESC;
-- [SESIÓN 2]  mitigación segura (cancelar solo esa consulta, sin matar la sesión):
--   SELECT pg_cancel_backend(<pid>);
-- CAPTURA: consulta lenta detectada + cancelación. Documenta en monitoreo/monitoreo.md (reporte de incidente).
