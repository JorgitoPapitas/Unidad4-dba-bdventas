# LAB 4.6 · Monitoreo, tablero, alertas e incidente

Evidencia: `evidencias/Capturas-Prueba-De-datos-locales.pdf`. Donde dice "no capturado", la salida no aparece en las capturas.

## 1. Tabla de métricas medidas
| Métrica | Unidad | PostgreSQL 16.15 | MongoDB 7.0.48 | Fuente |
|---|---|---|---|---|
| Tamaño de la base | MB | 127 MB (tabla con índices: 119 MB) | 2.12 MB totales en `test` (datos 5.57 MB sin comprimir, almacenamiento 1.64 MB, índices 0.48 MB) | `pg_database_size` / `db.stats()` |
| Conexiones activas / máximo | n | 1 active + 2 idle = 3 / máximo no capturado | no capturado | `pg_stat_activity` / `serverStatus().connections` |
| Throughput acumulado | operaciones | 714 commits, 21 rollbacks; 172,133 filas leídas (`tup_fetched`), 1,190,202 insertadas, 120 actualizadas | insert 50,000 · query 10 · update 5 · delete 0 · getmore 0 · command 203 | `pg_stat_database` / `opcounters` |
| Cache hit ratio / uso de caché | % | no calculado; los planes muestran solo `shared hit` (sin lecturas de disco) | no capturado | `blks_hit` y `blks_read` / `wiredTiger.cache` |
| Consultas activas | n | 2 (la consulta lenta y la de diagnóstico) | una operación `hello` de monitoreo | `pg_stat_activity` / `currentOp` |
| Latencia de la consulta de prueba | ms | A: 19.135 → 4.784 con índice; B: 24.898 → 36.518 con índice | consulta por cliente: 16 → 2 con índice (no son exactamente la misma consulta) | `EXPLAIN ANALYZE` / `executionStats` |
| Bloqueos / deadlocks | n | 1 bloqueo de fila y 1 deadlock provocados | no aplica (se probó `$inc` atómico) | `pg_stat_activity` y mensaje de error |
| Espacio del sistema de archivos | GB | no capturado | 62.43 usados de 1,081.10 | `db.stats()` (`fsUsedSize`, `fsTotalSize`) |
| Integridad | estado | no capturado (`VACUUM VERBOSE`) | `validate`: válida, sin errores | `validate` |

## 2. Tablero propuesto (maqueta, 8 indicadores)
Herramienta propuesta: Prometheus + exporters (postgres_exporter, mongodb_exporter) + Grafana. Es una propuesta; no se instaló.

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
| Espacio en disco bajo | < 15 % libre | 10 min | Alta | Limpiar respaldos y WAL, ampliar disco |
| Latencia p95 anormal | p95 > 500 ms | 5 min | Media | Revisar consultas lentas con EXPLAIN / profiler |
| Fallo de respaldo | Código de salida distinto de 0 | Inmediata | Crítica | Reejecutar el script y revisar espacio y permisos |

Los scripts `respaldo_postgres.ps1` y `respaldo_mongo.ps1` registran `EXITO` o `ERROR` con el código de salida en su historial; una alerta real leería esa línea.

## 4. Reporte de incidente (consulta lenta simulada en PostgreSQL)
| Paso | Registro |
|---|---|
| 25. Impacto, inicio y alcance | Se simuló una consulta de aproximadamente 20 segundos (`pg_sleep`) en una sesión. Ocupa una conexión (pid 135) pero no bloqueó a otras sesiones: la consulta de diagnóstico (pid 139) se ejecutó con normalidad. La hora exacta de inicio no se capturó; al tomar la captura llevaba 8 segundos |
| 26. Disponibilidad y recursos | Servicio disponible (respondió la consulta de diagnóstico). Conexiones de `bdventas`: 1 active y 2 idle. Base de 127 MB |
| 27. Sesiones/consultas anómalas y esperas | pid 135, state `active`, `wait_event_type = Timeout`, `wait_event = PgSleep`, con consulta `SELECT pg_sleep...`; duración visible de 8 segundos al momento de la captura |
| 28. Cambios recientes | Durante la sesión de pruebas: creación y eliminación de los índices temporales `idx_prueba_ciudad` e `idx_prueba_importe`, `REINDEX INDEX idx_ventas_cliente` e inserciones de prueba de 5,000 filas |
| 29. Reproducción controlada y planes | La consulta es una espera artificial, por lo que no tiene plan de ejecución que optimizar; se reproduce ejecutando `SELECT pg_sleep(20);` en otra sesión |
| 30. Mitigación, validación y causa raíz | La consulta terminó por sí sola al cumplirse los ~20 s. En un caso real se cancelaría solo esa consulta con `SELECT pg_cancel_backend(135);` (no se ejecutó en esta prueba). Causa raíz: consulta simulada de laboratorio, no una falla del motor |

Para MongoDB se ejecutó `db.currentOp({ active: true, secs_running: { $gte: 1 } })`; la captura solo muestra la operación `hello` de una conexión de mongosh (2 s), no una consulta lenta simulada (ver `mongodb/resultados_mongodb.md`, Lab 4.6).

Evidencias: PDF págs. 5, 6, 8, 14 y 15.
