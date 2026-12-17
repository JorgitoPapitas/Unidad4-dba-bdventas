# Resultados MongoDB

Motor: MongoDB (versión: `db.version()`). Base: `bdventas`, tabla/colección `ventas` con 50,000 registros.
Completa cada `____` con tus números reales (copia tiempos, filas/documentos examinados y tipo de scan de la salida).

## 0. Setup y datos de prueba

| Elemento | Registro |
|---|---|
| Motor y versión | ____ |
| Fecha / equipo | ____ / ____ |
| Objetivo de la prueba | Crear colección ventas con 50,000 documentos equivalentes a PostgreSQL |
| Comando o consulta ejecutada | `scripts/00_setup.js` |
| Resultado antes | ____ |
| Cambio aplicado | ____ |
| Resultado después | ____ |
| Interpretación y conclusión | ____ |
| Evidencia (nombre de captura/archivo) | `evidencias/mg_00_version_conteo.png` |

> Pista para interpretar: el conteo debe ser 50000.

## Lab 4.1 · Diagnóstico inicial

| Elemento | Registro |
|---|---|
| Motor y versión | ____ |
| Fecha / equipo | ____ / ____ |
| Objetivo de la prueba | Línea base: plan, docs examinados, conexiones, memoria, tamaño |
| Comando o consulta ejecutada | `scripts/01_diagnostico.js` |
| Resultado antes | ____ |
| Cambio aplicado | ____ |
| Resultado después | ____ |
| Interpretación y conclusión | ____ |
| Evidencia (nombre de captura/archivo) | `evidencias/mg_41_explain.png`, `mg_41_metricas.png` |

> Pista para interpretar: sin índice aparece COLLSCAN con docsExaminados = 50000 y pocos devueltos. Hipótesis 1: falta de índice en idcliente. Hipótesis 2: presión de caché WiredTiger o exceso de conexiones (evidencia: cache en uso vs máximo, connections).

## Lab 4.2 · Optimización de consultas

| Elemento | Registro |
|---|---|
| Motor y versión | ____ |
| Fecha / equipo | ____ / ____ |
| Objetivo de la prueba | Comparar consulta completa vs proyección y revisar estadísticas |
| Comando o consulta ejecutada | `scripts/02_optimizacion.js` |
| Resultado antes | ____ |
| Cambio aplicado | ____ |
| Resultado después | ____ |
| Interpretación y conclusión | ____ |
| Evidencia (nombre de captura/archivo) | `evidencias/mg_42_antes.png`, `mg_42_despues.png` |

> Pista para interpretar: sin índice los tres casos hacen COLLSCAN; la proyección reduce datos transferidos pero no documentos examinados. MongoDB no tiene ANALYZE: el motor mantiene sus estadísticas (se consultan con $collStats).

## Lab 4.3 · Índices

| Elemento | Registro |
|---|---|
| Motor y versión | ____ |
| Fecha / equipo | ____ / ____ |
| Objetivo de la prueba | Crear índice simple y compuesto, medir mejora y costo de escritura |
| Comando o consulta ejecutada | `scripts/03_indices.js` |
| Resultado antes | ____ |
| Cambio aplicado | ____ |
| Resultado después | ____ |
| Interpretación y conclusión | ____ |
| Evidencia (nombre de captura/archivo) | `evidencias/mg_43_antes.png`, `mg_43_despues.png`, `mg_43_escritura.png`, `mg_43_indices.png` |

> Pista para interpretar: con índice pasa de COLLSCAN a IXSCAN y docsExaminados baja de 50000 a ~25 (cliente); insertar con 5 índices es más lento. Mismo conjunto mínimo que en PostgreSQL.

## Lab 4.4 · Diseño documental y agregaciones

| Elemento | Registro |
|---|---|
| Motor y versión | ____ |
| Fecha / equipo | ____ / ____ |
| Objetivo de la prueba | Índice compuesto con ordenamiento, pipeline por cliente y comparación de esquemas |
| Comando o consulta ejecutada | `scripts/04_nosql.js` |
| Resultado antes | ____ |
| Cambio aplicado | ____ |
| Resultado después | ____ |
| Interpretación y conclusión | ____ |
| Evidencia (nombre de captura/archivo) | `evidencias/mg_44_indice_sort.png`, `mg_44_agregacion.png`, `mg_44_esquemas.png` |

> Pista para interpretar: el índice {estado, fecha_venta:-1} evita el SORT en memoria. Referenciado: sin duplicación pero requiere $lookup. Desnormalizado: 1 sola lectura, pero hay que actualizar copias y vigilar el tamaño del documento.

## Lab 4.5 · Concurrencia

| Elemento | Registro |
|---|---|
| Motor y versión | ____ |
| Fecha / equipo | ____ / ____ |
| Objetivo de la prueba | Probar $inc atómico con dos clientes simultáneos |
| Comando o consulta ejecutada | `scripts/05_concurrencia.js` |
| Resultado antes | ____ |
| Cambio aplicado | ____ |
| Resultado después | ____ |
| Interpretación y conclusión | ____ |
| Evidencia (nombre de captura/archivo) | `evidencias/mg_45_inc_dos_clientes.png` |

> Pista para interpretar: stock inicial 10000, dos clientes restan 1000 veces cada uno: el resultado correcto es 8000, sin pérdida de actualizaciones, porque $inc es atómico a nivel de documento. Las transacciones multidocumento requieren replica set.

## Lab 4.6 · Monitoreo y diagnóstico

| Elemento | Registro |
|---|---|
| Motor y versión | ____ |
| Fecha / equipo | ____ / ____ |
| Objetivo de la prueba | Métricas, profiler de consultas lentas y validate |
| Comando o consulta ejecutada | `scripts/06_monitoreo.js` + `../monitoreo/monitoreo.md` |
| Resultado antes | ____ |
| Cambio aplicado | ____ |
| Resultado después | ____ |
| Interpretación y conclusión | ____ |
| Evidencia (nombre de captura/archivo) | `evidencias/mg_46_metricas.png`, `mg_46_profiler.png` |

> Pista para interpretar: el profiler registra la consulta sin índice (planSummary COLLSCAN, docsExamined 50000); validate confirma que la colección es válida.

## Lab 4.7 · Automatización (respaldo y restauración)

| Elemento | Registro |
|---|---|
| Motor y versión | ____ |
| Fecha / equipo | ____ / ____ |
| Objetivo de la prueba | Respaldar con mongodump y restaurar en BDventas_restore |
| Comando o consulta ejecutada | `../respaldos/backup_mongo.sh`, `../respaldos/restaurar_prueba.md` |
| Resultado antes | ____ |
| Cambio aplicado | ____ |
| Resultado después | ____ |
| Interpretación y conclusión | ____ |
| Evidencia (nombre de captura/archivo) | `evidencias/mg_47_backup.png`, `mg_47_restore.png` |

> Pista para interpretar: el restore debe devolver 50000 documentos; registra duración, tamaño y código de salida.

