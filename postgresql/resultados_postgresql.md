# Resultados PostgreSQL

| Dato | Valor |
|---|---|
| Motor y versión | PostgreSQL 16.15 (Debian 16.15-1.pgdg13+2) en contenedor Docker `pg_practica` |
| Clientes usados | VS Code con SQLTools (consultas y EXPLAIN) y `psql` dentro del contenedor (sesiones de concurrencia) |
| Base / tabla | `bdventas` / `ventas` (id, idcliente, fecha_venta, importe, estado, ciudad) |
| Tamaño de la tabla | 970,000 filas al restaurar el respaldo (ver Lab 4.7) |
| Fecha de las pruebas | 17 de diciembre de 2026 |
| Evidencia | `evidencias/Capturas-Prueba-De-datos-locales.pdf` (se cita la página de cada captura) |

> Nota: el PDF base pedía 50,000 registros, pero el conteo de la restauración fue de 970,000 filas, por lo que las mediciones de este archivo son sobre una tabla de ese orden de magnitud (alrededor de 970,000 filas, con pequeñas inserciones de prueba entre mediciones).
> Las capturas del setup inicial (CREATE DATABASE, CREATE TABLE y la carga masiva) no están en el PDF; el estado resultante se comprueba con el conteo de la restauración y el tamaño de la base.

---

## Lab 4.1 · Diagnóstico inicial

| Elemento | Registro |
|---|---|
| Motor y versión | PostgreSQL 16.15 |
| Fecha / equipo | 17/12/2026 |
| Objetivo de la prueba | Medir la línea base de dos consultas representativas y el estado general del servidor |
| Comando o consulta ejecutada | Consulta A: `EXPLAIN (ANALYZE, BUFFERS) SELECT id, fecha_venta, importe FROM Ventas WHERE idcliente = 101;` · Consulta B: `EXPLAIN (ANALYZE, BUFFERS) SELECT id, idcliente, importe FROM Ventas WHERE estado = 'Pagada' AND fecha_venta >= DATE '2025-06-01' AND fecha_venta < DATE '2025-07-01';` |
| Resultado antes (sin índices específicos) | **A:** Gather con 2 workers (planeados y lanzados) y Parallel Seq Scan; filtro `idcliente = 101`; Rows Removed by Filter: 318,168 (por proceso); 496 filas devueltas; Buffers shared hit=8043; **Execution Time: 19.135 ms** (Planning 0.024 ms). **B:** mismo plan (Gather + Parallel Seq Scan); Rows Removed by Filter: 311,555; 20,334 filas devueltas; Buffers shared hit=8043; **Execution Time: 24.898 ms** (Planning 0.061 ms) |
| Cambio aplicado | Ninguno (línea base) |
| Resultado después | No aplica; se compara en el Lab 4.3 |
| Interpretación y conclusión | **Hipótesis 1:** falta de índice en `idcliente` y en `(estado, fecha_venta)`. Se confirma: ambos planes leen toda la tabla (8,043 buffers) y descartan cientos de miles de filas por proceso para devolver unas cuantas. **Hipótesis 2:** presión de memoria o de conexiones. No se confirma: todos los buffers son `shared hit` (cero lecturas de disco) y el servidor tenía solo 3 conexiones (1 activa y 2 inactivas, ver abajo). La causa principal de la lentitud relativa es el escaneo completo |
| Evidencia (captura) | PDF pág. 2 (consultas A y B primera vez) |

Métricas generales del servidor registradas en esta etapa (PDF pág. 5):

| Métrica | Valor |
|---|---|
| Tamaño de la base `bdventas` | 127 MB |
| Tamaño de la tabla `ventas` con sus índices | 119 MB |
| Conexiones por estado (`pg_stat_activity`) | active: 1 · idle: 2 |
| `xact_commit` / `xact_rollback` | 714 / 21 |
| `tup_fetched` / `tup_inserted` / `tup_updated` | 172,133 / 1,190,202 / 120 |

Los valores de `max_connections` y `shared_buffers` no se capturaron.

---

## Lab 4.2 · Optimización de consultas

| Elemento | Registro |
|---|---|
| Motor y versión | PostgreSQL 16.15 |
| Fecha / equipo | 17/12/2026 |
| Objetivo de la prueba | Escribir las consultas de forma que el optimizador pueda aprovechar índices y actualizar las estadísticas |
| Comando o consulta ejecutada | Las mismas consultas A y B del Lab 4.1, ya con proyección de columnas (sin `SELECT *`) y con el filtro de fecha como rango (`>= DATE '2025-06-01' AND < DATE '2025-07-01'`) en lugar de aplicar una función a la columna; después `ANALYZE Ventas;` |
| Resultado antes | A: 19.135 ms · B: 24.898 ms (Parallel Seq Scan, ver Lab 4.1) |
| Cambio aplicado | Proyección limitada, rango de fechas sargable y `ANALYZE Ventas;` (ejecutado en el script tras crear los índices) |
| Resultado después | Con estadísticas e índices disponibles: A: 4.784 ms · B: 36.518 ms (detalle en el Lab 4.3) |
| Interpretación y conclusión | Escribir el filtro como rango y pedir solo las columnas necesarias es lo que permite que el optimizador considere un índice; no garantiza que lo convenga, porque eso depende de la selectividad (ver B en el Lab 4.3) |
| Evidencia (captura) | PDF págs. 2 y 3. No se incluyó captura de la versión "antes" con función sobre la fecha ni de la salida de `pg_stat_user_tables` tras el `ANALYZE` |

---

## Lab 4.3 · Índices y costo de escritura

| Elemento | Registro |
|---|---|
| Motor y versión | PostgreSQL 16.15 |
| Fecha / equipo | 17/12/2026 |
| Objetivo de la prueba | Crear un índice simple y uno compuesto, medir la mejora en lectura y el costo en escritura |
| Comando o consulta ejecutada | `CREATE INDEX idx_ventas_cliente ON Ventas(idcliente);` · `CREATE INDEX idx_ventas_estado_fecha ON Ventas(estado, fecha_venta);` · `ANALYZE Ventas;` · inserción de prueba: `EXPLAIN ANALYZE INSERT INTO Ventas (...) SELECT ... FROM generate_series(1, 5000);` · índices temporales `idx_prueba_ciudad` (ciudad) e `idx_prueba_importe` (importe), eliminados con `DROP INDEX`; `REINDEX INDEX idx_ventas_cliente;` |
| Resultado antes | A: Parallel Seq Scan, 19.135 ms, 8,043 buffers. B: Parallel Seq Scan, 24.898 ms, 8,043 buffers. Inserción de 5,000 filas sin índices extra: **15.672 ms** |
| Cambio aplicado | Índice simple en `idcliente` e índice compuesto en `(estado, fecha_venta)` |
| Resultado después | **A:** Bitmap Index Scan sobre `idx_ventas_cliente` + Bitmap Heap Scan; Heap Blocks exact=556; Buffers shared hit=559; **Execution Time: 4.784 ms** (Planning 3.503 ms). **B:** Bitmap Index Scan sobre `idx_ventas_estado_fecha` + Bitmap Heap Scan; Heap Blocks exact=8,748; Buffers shared hit=8,784; **Execution Time: 36.518 ms**. **Inserción de 5,000 filas:** con los 2 índices: **74.324 ms**; con 2 índices + 2 temporales (4 en total): **464.788 ms** |
| Interpretación y conclusión | **A mejora:** 19.135 → 4.784 ms (aprox. 75 % menos tiempo, 4 veces más rápida) y de 8,043 a 559 buffers (93 % menos), porque el filtro por cliente es muy selectivo (~500 filas de ~970,000). **B no mejora:** pasó de 24.898 a 36.518 ms (47 % más lenta). Devuelve ~20,000 filas (≈2 % de la tabla) distribuidas por toda la tabla, así que el Bitmap Heap Scan visita 8,748 bloques, prácticamente todos, y además pierde el paralelismo que sí tenía el Seq Scan. **Costo de escritura:** insertar 5,000 filas pasó de 15.672 ms (sin índices extra) a 74.324 ms con 2 índices (4.7 veces) y a 464.788 ms con 4 (29.7 veces). **Conjunto mínimo propuesto:** mantener `idx_ventas_cliente`. El compuesto `(estado, fecha_venta)` no se justifica para un rango de un mes con estos datos; solo conviene si las consultas reales son más selectivas. Los índices en `ciudad` e `importe` se descartaron y eliminaron: `ciudad` tiene solo 5 valores y ninguna consulta medida los usa, y su costo de escritura fue el mayor |
| Evidencia (captura) | PDF págs. 1 (inserciones de 5,000 filas), 3 (A y B con índices) y 4 (inserción con índices temporales) |

---

## Lab 4.5 · Concurrencia controlada

Dos sesiones `psql` abiertas en la terminal de VS Code con `docker exec -it pg_practica psql -U postgres -d bdventas`.

| Elemento | Registro |
|---|---|
| Motor y versión | PostgreSQL 16.15 |
| Fecha / equipo | 17/12/2026 |
| Objetivo de la prueba | Observar un bloqueo de fila y un deadlock entre dos transacciones |
| Comando o consulta ejecutada | **Bloqueo:** sesión 1 `BEGIN; UPDATE Ventas SET importe = importe + 10 WHERE id = 1;` (sin COMMIT); sesión 2 `BEGIN; UPDATE Ventas SET importe = importe + 20 WHERE id = 1;` (queda esperando); consulta de diagnóstico `SELECT pid, wait_event_type, wait_event, state, query FROM pg_stat_activity WHERE wait_event_type = 'Lock';` **Deadlock:** sesión 1 `BEGIN; UPDATE ... +1 WHERE id = 1;` y luego `UPDATE ... +1 WHERE id = 2;`; sesión 2 `BEGIN; UPDATE ... +1 WHERE id = 2;` y luego `UPDATE ... +1 WHERE id = 1;` |
| Resultado antes | Sin bloqueos |
| Cambio aplicado | Transacciones abiertas en paralelo sobre las mismas filas |
| Resultado después | **Bloqueo:** pid 72, `wait_event_type = Lock`, `wait_event = transactionid`, state active, consulta `UPDATE Ventas SET importe = importe + 20 WHERE id = 1;`. **Deadlock:** `ERROR: deadlock detected`. DETAIL: el proceso 72 espera un ShareLock sobre la transacción 794 bloqueada por el proceso 65, y el proceso 65 espera un ShareLock sobre la transacción 795 bloqueada por el proceso 72. CONTEXT: al actualizar la tupla (9558,55) de la relación `ventas`. La sesión que recibió el error quedó en estado abortado (`bdventas=!#`) y la otra pudo completar su `UPDATE` |
| Interpretación y conclusión | El segundo `UPDATE` sobre la misma fila espera hasta que la primera transacción hace COMMIT o ROLLBACK (bloqueo de fila, `transactionid`). En el deadlock las dos transacciones se esperan en ciclo; PostgreSQL lo detecta y aborta una para liberar a la otra. Prevención: actualizar siempre las filas en el mismo orden, mantener transacciones cortas y reintentar la transacción abortada |
| Evidencia (captura) | PDF pág. 4 (bloqueo y mensaje de deadlock) |

No se probó el nivel de aislamiento REPEATABLE READ (parte opcional).

---

## Lab 4.6 · Monitoreo y diagnóstico

| Elemento | Registro |
|---|---|
| Motor y versión | PostgreSQL 16.15 |
| Fecha / equipo | 17/12/2026 |
| Objetivo de la prueba | Obtener métricas del servidor y detectar en vivo una consulta lenta simulada |
| Comando o consulta ejecutada | `SELECT pg_size_pretty(pg_database_size(current_database())) AS tamano_bd, pg_size_pretty(pg_total_relation_size('ventas')) AS tamano_tabla_e_indices;` · `SELECT state, COUNT(*) AS conexiones FROM pg_stat_activity WHERE datname = current_database() GROUP BY state;` · `SELECT datname, xact_commit, xact_rollback, tup_fetched, tup_inserted, tup_updated, ... FROM pg_stat_database WHERE datname = current_database();` · consulta lenta simulada (`pg_sleep`, aprox. 20 s) en una sesión y, desde otra, `SELECT pid, now() - query_start AS duracion, state, wait_event_type, wait_event, query FROM pg_stat_activity WHERE state <> 'idle' ORDER BY duracion DESC;` |
| Resultado antes | No se capturó un estado previo |
| Cambio aplicado | Se lanzó la consulta lenta simulada |
| Resultado después | Tamaño de la base 127 MB y de la tabla con índices 119 MB; conexiones: 1 active y 2 idle; contadores en el Lab 4.1. Consulta lenta: pid 135, state active, `wait_event_type = Timeout`, `wait_event = PgSleep`, con 8 segundos transcurridos al momento de la captura; el pid 139 es la propia consulta de diagnóstico |
| Interpretación y conclusión | La consulta lenta se identifica por su duración y por `wait_event = PgSleep` (en un caso real se vería la espera de CPU, E/S o bloqueo), sin afectar a la consulta de diagnóstico, que respondió normalmente. Detalle del incidente en `monitoreo/monitoreo.md`. No se capturaron `max_connections`, el cache hit ratio ni el `VACUUM (VERBOSE, ANALYZE)` |
| Evidencia (captura) | PDF págs. 5 y 6 |

---

## Lab 4.7 · Respaldo y restauración

| Elemento | Registro |
|---|---|
| Motor y versión | PostgreSQL 16.15 |
| Fecha / equipo | 17/12/2026 |
| Objetivo de la prueba | Respaldar `bdventas` con `pg_dump` y comprobar que se puede restaurar |
| Comando o consulta ejecutada | `powershell -ExecutionPolicy Bypass -File .\respaldo_postgres.ps1` (ver `respaldos/respaldo_postgres.ps1`); restauración en `bdventas_prueba` con `pg_restore` (ver `respaldos/restaurar_prueba.md`) |
| Resultado antes | Sin respaldo |
| Cambio aplicado | Respaldo en formato custom (`-Fc`) |
| Resultado después | `[20261217_214540] EXITO`, duración 2.45 s, código de salida 0, tamaño 12,301.53 KB, archivo `BDventas_20261217_214540.dump`. Restauración: `SELECT COUNT(*) FROM Ventas;` en `bdventas_prueba` devolvió **970,000** filas |
| Interpretación y conclusión | El respaldo y la restauración funcionan: la base restaurada contiene 970,000 filas en `ventas` (el conteo de la tabla original no se capturó, así que la comparación exacta no queda documentada). Quedó registrado un primer intento de `docker cp` que falló por un nombre de archivo incorrecto (`BD_Final.dump`); se corrigió con el nombre real del respaldo |
| Evidencia (captura) | PDF págs. 6 y 7 |
