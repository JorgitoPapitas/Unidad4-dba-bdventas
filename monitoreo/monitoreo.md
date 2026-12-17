# LAB 4.6 · Monitoreo, tablero, alertas e incidente

## 1. Tabla de métricas medidas
| Métrica | Unidad | PostgreSQL (valor) | MongoDB (valor) | Fuente |
|---|---|---|---|---|
| Tamaño de la base | MB | ____ | ____ | pg_database_size / dbStats |
| Conexiones activas / máximo | n | ____ / ____ | ____ / ____ | pg_stat_activity, max_connections / serverStatus().connections |
| Throughput | ops/s | ____ | ____ | pg_stat_database / opcounters |
| Cache hit ratio / uso de caché | % | ____ | ____ | blks_hit vs blks_read / WiredTiger cache |
| Consultas activas | n | ____ | ____ | pg_stat_activity / currentOp |
| Latencia de la consulta de prueba | ms | ____ | ____ | EXPLAIN ANALYZE / executionStats |
| Bloqueos / deadlocks | n | ____ | N/A | pg_stat_database.deadlocks |

## 2. Tablero propuesto (maqueta, ≥ 6 indicadores)
Herramienta propuesta: Prometheus + exporters (postgres_exporter, mongodb_exporter) + Grafana.

| # | Indicador (panel) | Unidad | Tipo de gráfico |
|---|---|---|---|
| 1 | Disponibilidad del servicio | up/down | Stat |
| 2 | Latencia p95 de consultas | ms | Serie de tiempo |
| 3 | Throughput (tx/s u ops/s) | ops/s | Serie de tiempo |
| 4 | Conexiones activas vs máximo | n / % | Gauge |
| 5 | Espacio en disco / tamaño de BD | GB / % | Gauge |
| 6 | Cache hit ratio | % | Serie de tiempo |
| 7 | Consultas lentas | n/min | Barras |
| 8 | Bloqueos y deadlocks | n | Stat |

## 3. Alertas
| Alerta | Condición / umbral | Duración | Severidad | Acción sugerida |
|---|---|---|---|---|
| Servicio no disponible | Falla de conexión al motor | 1 min | Crítica | Revisar `docker ps` y logs, reiniciar contenedor |
| Conexiones cercanas al máximo | > 80 % de max_connections | 5 min | Alta | Revisar sesiones inactivas y pool de la aplicación |
| Espacio en disco bajo | < 15 % libre | 10 min | Alta | Limpiar respaldos/WAL, ampliar disco |
| Latencia p95 anormal | p95 > 500 ms | 5 min | Media | Revisar consultas lentas con EXPLAIN / profiler |
| Fallo de respaldo | Código de salida ≠ 0 | Inmediata | Crítica | Reejecutar script y revisar espacio/permisos |

## 4. Reporte de incidente (consulta lenta simulada)
| Paso | Registro |
|---|---|
| 25. Impacto, inicio y alcance | ____ (ej. consulta de 40 s bloqueando una conexión; inició a las __:__; afecta a la sesión X) |
| 26. Disponibilidad y recursos | ____ (servicio activo, conexiones x/y, tamaño BD) |
| 27. Sesiones/consultas anómalas y esperas | ____ (pid, duración, wait_event = PgSleep / profiler MongoDB) |
| 28. Cambios recientes | ____ (índices creados, carga de datos, etc.) |
| 29. Reproducción controlada y planes | ____ |
| 30. Mitigación, validación y causa raíz | ____ (pg_cancel_backend(pid); causa raíz: consulta sin índice / sleep simulado) |

Evidencias: `postgresql/evidencias/pg_46_*.png`, `mongodb/evidencias/mg_46_*.png`
