# Resultados PostgreSQL

Motor: PostgreSQL (versión: `SELECT version();`). Base: `bdventas`, tabla/colección `ventas` con 50,000 registros.
Completa cada `____` con tus números reales (copia tiempos, filas/documentos examinados y tipo de scan de la salida).

## 0. Setup y datos de prueba

| Elemento | Registro |
|---|---|
| Motor y versión | ____ |
| Fecha / equipo | ____ / ____ |
| Objetivo de la prueba | Crear bdventas, tabla ventas y 50,000 registros |
| Comando o consulta ejecutada | `scripts/00_setup.sql` |
| Resultado antes | ____ |
| Cambio aplicado | ____ |
| Resultado después | ____ |
| Interpretación y conclusión | ____ |
| Evidencia (nombre de captura/archivo) | `evidencias/pg_00_version.png`, `pg_00_conteo_ciudades.png` |

> Pista para interpretar: el conteo total debe ser 50000 y la suma por ciudad también.

## Lab 4.1 · Diagnóstico inicial

| Elemento | Registro |
|---|---|
| Motor y versión | ____ |
| Fecha / equipo | ____ / ____ |
| Objetivo de la prueba | Medir línea base: tiempo, filas examinadas, sesiones, tamaño |
| Comando o consulta ejecutada | `scripts/01_diagnostico.sql` |
| Resultado antes | ____ |
| Cambio aplicado | ____ |
| Resultado después | ____ |
| Interpretación y conclusión | ____ |
| Evidencia (nombre de captura/archivo) | `evidencias/pg_41_explain_cliente.png`, `pg_41_metricas.png` |

> Pista para interpretar: sin índice aparece Seq Scan con ~49,975 filas descartadas (Rows Removed by Filter). Hipótesis 1: falta de índice en idcliente (evidencia: Seq Scan + muchas filas descartadas). Hipótesis 2: saturación de conexiones o poca caché (evidencia: conexiones vs max_connections, shared_buffers, cache hit %).

## Lab 4.2 · Optimización de consultas

| Elemento | Registro |
|---|---|
| Motor y versión | ____ |
| Fecha / equipo | ____ / ____ |
| Objetivo de la prueba | Reescribir filtro de fecha por rango, proyectar columnas y actualizar estadísticas |
| Comando o consulta ejecutada | `scripts/02_optimizacion.sql` |
| Resultado antes | ____ |
| Cambio aplicado | ____ |
| Resultado después | ____ |
| Interpretación y conclusión | ____ |
| Evidencia (nombre de captura/archivo) | `evidencias/pg_42_antes.png`, `pg_42_despues.png` |

> Pista para interpretar: aplicar función (EXTRACT) a la columna impide usar un índice; el rango sí puede usarlo. Seleccionar solo las columnas necesarias reduce el ancho de fila. ANALYZE actualiza last_analyze y n_live_tup.

## Lab 4.3 · Índices

| Elemento | Registro |
|---|---|
| Motor y versión | ____ |
| Fecha / equipo | ____ / ____ |
| Objetivo de la prueba | Crear índice simple y compuesto, medir mejora y costo de escritura |
| Comando o consulta ejecutada | `scripts/03_indices.sql` |
| Resultado antes | ____ |
| Cambio aplicado | ____ |
| Resultado después | ____ |
| Interpretación y conclusión | ____ |
| Evidencia (nombre de captura/archivo) | `evidencias/pg_43_sin_indice.png`, `pg_43_con_indice.png`, `pg_43_costo_escritura.png`, `pg_43_tam_indices.png` |

> Pista para interpretar: con índice el plan cambia de Seq Scan a Index/Bitmap Scan y baja el tiempo y los buffers leídos; el INSERT con 5 índices tarda más que sin índices. Conjunto mínimo propuesto: idx_ventas_cliente e idx_ventas_estado_fecha. No crearía índices solos en estado (2 valores) ni ciudad (5 valores) por baja selectividad.

## Lab 4.5 · Concurrencia

| Elemento | Registro |
|---|---|
| Motor y versión | ____ |
| Fecha / equipo | ____ / ____ |
| Objetivo de la prueba | Observar bloqueo de fila y deadlock con dos sesiones |
| Comando o consulta ejecutada | `scripts/04_concurrencia.sql` |
| Resultado antes | ____ |
| Cambio aplicado | ____ |
| Resultado después | ____ |
| Interpretación y conclusión | ____ |
| Evidencia (nombre de captura/archivo) | `evidencias/pg_45_espera.png`, `pg_45_pgstatactivity.png`, `pg_45_deadlock.png` |

> Pista para interpretar: la sesión 2 queda esperando (wait_event_type=Lock) hasta que la sesión 1 hace COMMIT; en el deadlock PostgreSQL detecta el ciclo y aborta una transacción (ERROR: deadlock detected). Prevención: orden consistente de acceso y transacciones cortas.

## Lab 4.6 · Monitoreo y diagnóstico

| Elemento | Registro |
|---|---|
| Motor y versión | ____ |
| Fecha / equipo | ____ / ____ |
| Objetivo de la prueba | Obtener métricas, simular consulta lenta y diagnosticarla |
| Comando o consulta ejecutada | `scripts/05_monitoreo.sql` + `../monitoreo/monitoreo.md` |
| Resultado antes | ____ |
| Cambio aplicado | ____ |
| Resultado después | ____ |
| Interpretación y conclusión | ____ |
| Evidencia (nombre de captura/archivo) | `evidencias/pg_46_metricas.png`, `pg_46_consulta_lenta.png` |

> Pista para interpretar: la consulta pg_sleep aparece en pg_stat_activity con su duración; se mitiga con pg_cancel_backend(pid) sin tumbar el servicio.

## Lab 4.7 · Automatización (respaldo y restauración)

| Elemento | Registro |
|---|---|
| Motor y versión | ____ |
| Fecha / equipo | ____ / ____ |
| Objetivo de la prueba | Respaldar con pg_dump y comprobar restauración en bdventas_restore |
| Comando o consulta ejecutada | `../respaldos/backup_pg.sh`, `../respaldos/restaurar_prueba.md` |
| Resultado antes | ____ |
| Cambio aplicado | ____ |
| Resultado después | ____ |
| Interpretación y conclusión | ____ |
| Evidencia (nombre de captura/archivo) | `evidencias/pg_47_backup.png`, `pg_47_restore.png` |

> Pista para interpretar: el restore debe devolver 50000 filas; registra duración, tamaño y código de salida (0 = éxito).

