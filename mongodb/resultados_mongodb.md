# Resultados MongoDB

| Dato | Valor |
|---|---|
| Motor y versión | MongoDB 7.0.48 en contenedor Docker `mongo_practica` (cliente mongosh 2.14.3) |
| Cliente usado | VS Code con la extensión de MongoDB (Playground) y `mongosh` en la terminal del contenedor |
| Colección de pruebas | `ventas` (idcliente, fecha_venta, importe, estado, ciudad) con 50,000 documentos |
| Bases usadas | `test` (colección `test.ventas`, con la que se hicieron los explain, `db.stats()` y `validate`) y `BDventas` (que después quedó también con 50,000 documentos en `ventas`, según el respaldo del 17/12/2026 a las 22:58) |
| Fecha de las pruebas | 17 de diciembre de 2026 |
| Evidencia | `evidencias/Capturas-Prueba-De-datos-locales.pdf` (se cita la página de cada captura) |

> Nota: el Playground no ejecutó todos los bloques en la misma base. Los explain, `db.stats()`, `validate` y la agregación del Lab 4.4 aparecen en `test.ventas`; `ejemplo_referenciado` quedó en `BDventas` y `ejemplo_desnormalizado` en `test`. Las inserciones de las pruebas de escritura (5,000 + 5,000 documentos) quedaron en `BDventas`. Cada resultado indica la pestaña de resultados donde se ve la base usada.

---

## 0. Setup y datos de prueba

| Elemento | Registro |
|---|---|
| Motor y versión | MongoDB 7.0.48 |
| Fecha / equipo | 17/12/2026 |
| Objetivo de la prueba | Crear la colección `ventas` con 50,000 documentos equivalentes a la tabla de PostgreSQL |
| Comando o consulta ejecutada | Playground: 10 lotes de 5,000 documentos con `insertMany`; cada documento con `idcliente` aleatorio (1 a 2000), `fecha_venta` (base 2025-01-01 más hasta 698 días), `importe` (50 a 15,000), `estado` (Pagada o Pendiente) y `ciudad` (Culiacan, Los Mochis, Guasave, Guamuchil, Mazatlan); después `db.ventas.countDocuments();` |
| Resultado antes | Colección inexistente |
| Cambio aplicado | Carga de 50,000 documentos |
| Resultado después | `db.stats()`: objects 50,000; avgObjSize 116.86 bytes; dataSize 5,842,879 bytes (5.57 MB); storageSize 1,716,224 bytes (1.64 MB); un solo índice (`_id`) de 507,904 bytes (0.48 MB); totalSize 2,224,128 bytes (2.12 MB). `opcounters.insert` = 50,000 |
| Interpretación y conclusión | La carga fue correcta: el conteo de objetos coincide con lo insertado (50,000) |
| Evidencia (captura) | PDF págs. 7 y 8 |

---

## Lab 4.1 · Diagnóstico inicial

| Elemento | Registro |
|---|---|
| Motor y versión | MongoDB 7.0.48 |
| Fecha / equipo | 17/12/2026 |
| Objetivo de la prueba | Medir la línea base de las consultas por cliente y por estado y rango de fecha, y el estado general del servidor |
| Comando o consulta ejecutada | `db.ventas.find({ idcliente: 101 }).explain("executionStats");` · Consulta A: `db.ventas.find({ idcliente: 101 }, { fecha_venta: 1, importe: 1 }).explain("executionStats");` · Consulta B: `db.ventas.find({ estado: "Pagada", fecha_venta: { $gte: ISODate("2025-06-01T00:00:00Z"), $lt: ISODate("2025-07-01T00:00:00Z") } }, { idcliente: 1, importe: 1 }).explain("executionStats");` · `db.serverStatus().opcounters;` · `db.stats();` |
| Resultado antes (sin índices adicionales) | `find({idcliente: 101})`: **COLLSCAN**, 33 documentos devueltos, **executionTimeMillis 16**, totalKeysExamined 0, **totalDocsExamined 50,000**. Consulta A: COLLSCAN, 33 devueltos, 50,000 documentos examinados, executionTimeMillisEstimate 1 ms. Consulta B: COLLSCAN, 1,067 devueltos, 50,000 documentos examinados, executionTimeMillisEstimate 2 ms. `opcounters`: insert 50,000, query 10, update 5, delete 0, getmore 0, command 203 |
| Cambio aplicado | Ninguno (línea base) |
| Resultado después | No aplica; se compara en el Lab 4.3 |
| Interpretación y conclusión | **Hipótesis 1:** falta de índice. Se confirma: para devolver 33 documentos el motor examina los 50,000 (COLLSCAN, 0 claves de índice). **Hipótesis 2:** presión de caché o de conexiones. No se pudo evaluar: las salidas de `serverStatus().mem`, `wiredTiger.cache` y `connections` no aparecen en las capturas (solo se ve el resultado de `db.stats()`). Se observa además que el almacenamiento es pequeño (2.12 MB totales), por lo que la caché no parece ser el cuello de botella |
| Evidencia (captura) | PDF págs. 7, 8 y 11 |

---

## Lab 4.2 · Optimización de consultas

| Elemento | Registro |
|---|---|
| Motor y versión | MongoDB 7.0.48 |
| Fecha / equipo | 17/12/2026 |
| Objetivo de la prueba | Comparar una consulta costosa con su reescritura por rango y proyección, y revisar la paginación por clave |
| Comando o consulta ejecutada | **Costosa:** `db.ventas.find({ $expr: { $and: [ { $eq: [{ $year: "$fecha_venta" }, 2025] }, { $eq: [{ $month: "$fecha_venta" }, 6] } ] } }).explain("executionStats");` **Reescrita:** `db.ventas.find({ fecha_venta: { $gte: ISODate("2025-06-01T00:00:00Z"), $lt: ISODate("2025-07-01T00:00:00Z") } }, { idcliente: 1, importe: 1, _id: 0 }).explain("executionStats");` **Estadísticas:** `db.ventas.stats();` **Paginación:** se toma el `_id` del documento 1000 (`skip(1000).limit(1)`) y se consulta `find({ _id: { $gt: docRef._id } }, { fecha_venta: 1, importe: 1 }).sort({ _id: 1 }).limit(100).explain("executionStats");` |
| Resultado antes | Consulta costosa: winningPlan **COLLSCAN** con filtro `$expr` ($year y $month sobre `fecha_venta`) |
| Cambio aplicado | Filtro por rango de fechas y proyección de solo `idcliente` e `importe` |
| Resultado después | Reescrita: **PROJECTION_SIMPLE sobre COLLSCAN** con el filtro `fecha_venta >= 2025-06-01 y < 2025-07-01`. Paginación: **LIMIT > PROJECTION_SIMPLE > FETCH > IXSCAN** sobre el índice `_id_`. `db.ventas.stats()` muestra un archivo de colección de 1,716,224 bytes |
| Interpretación y conclusión | Sin un índice en `fecha_venta`, tanto la consulta con funciones de fecha como la reescrita por rango recorren toda la colección; la reescritura prepara la consulta para usar un índice (el rango es sargable, la función no) y reduce los datos devueltos con la proyección. La paginación por `_id` sí usa un índice (el de `_id` existe siempre) y evita el costo creciente de `skip()`. MongoDB no tiene un equivalente a `ANALYZE`: mantiene sus estadísticas internamente y se consultan con `stats()`. Los tiempos de ejecución de estas consultas no son legibles en las capturas |
| Evidencia (captura) | PDF págs. 9 y 10 |

---

## Lab 4.3 · Índices y costo de escritura

| Elemento | Registro |
|---|---|
| Motor y versión | MongoDB 7.0.48 |
| Fecha / equipo | 17/12/2026 |
| Objetivo de la prueba | Crear índices para las consultas A y B, medir la mejora en lectura y el costo de escritura |
| Comando o consulta ejecutada | Índices resultantes en `test.ventas` (según `validate`): `idcliente_1` y `estado_1_fecha_venta_-1`. Se repitieron las consultas A y B. Prueba de escritura: se midió con `Date.now()` el `insertMany` de 5,000 documentos, primero sin índices extra y luego con índices extra (`{ ciudad: 1 }` e `{ importe: 1 }`, eliminados después con `dropIndex`; revisión con `getIndexes()` y `$indexStats`) |
| Resultado antes | A: COLLSCAN, 33 devueltos, 50,000 documentos examinados. B: COLLSCAN, 1,067 devueltos, 50,000 documentos examinados. Inserción de 5,000 documentos sin índices extra: **69 ms** |
| Cambio aplicado | Índice simple `{ idcliente: 1 }` e índice compuesto `{ estado: 1, fecha_venta: -1 }` |
| Resultado después | **A:** PROJECTION_SIMPLE > FETCH > IXSCAN; 33 devueltos; **executionTimeMillis 2**; totalKeysExamined 33; **totalDocsExamined 33**. **B:** índice compuesto con límites `estado ["Pagada","Pagada"]` y rango de `fecha_venta`; 1,067 devueltos; **executionTimeMillis 4**; totalKeysExamined 1,067; **totalDocsExamined 1,067**. Inserción de 5,000 documentos con índices extra: **52 ms** |
| Interpretación y conclusión | **Lectura:** los documentos examinados bajaron de 50,000 a 33 en A (99.9 % menos) y de 50,000 a 1,067 en B (97.9 % menos), y el tiempo de A pasó de 16 ms (consulta equivalente sin proyección, Lab 4.1) a 2 ms (no son exactamente la misma consulta). En B la selectividad es parecida a la de PostgreSQL (≈2 % de los documentos) y el índice compuesto reduce los documentos examinados a los que cumplen el filtro; en tiempo la diferencia no es apreciable (estimado de 2 ms en el COLLSCAN contra 4 ms medidos con el índice), porque la colección es pequeña (1.6 MB) y ambas ejecuciones son de pocos milisegundos. **Escritura:** la medición no muestra el sobrecosto esperado (69 ms sin índices extra contra 52 ms con índices extra); con lotes tan pequeños (5,000 documentos) y una sola ejecución de cada uno, la diferencia queda dentro del ruido (la primera inserción incluye el calentamiento del motor), por lo que no se puede concluir el costo de escritura de los índices con estos datos; habría que repetir la prueba varias veces con lotes mayores. **Conjunto mínimo propuesto:** `{ idcliente: 1 }` y `{ estado: 1, fecha_venta: -1 }`; no se justifican índices en `ciudad` ni `importe` |
| Evidencia (captura) | PDF págs. 12 y 13 |

---

## Lab 4.4 · Diseño documental y agregaciones

| Elemento | Registro |
|---|---|
| Motor y versión | MongoDB 7.0.48 |
| Fecha / equipo | 17/12/2026 |
| Objetivo de la prueba | Probar un pipeline de agregación y comparar un diseño referenciado contra uno desnormalizado |
| Comando o consulta ejecutada | `db.ventas.find({ estado: "Pagada" }).sort({ fecha_venta: -1 }).limit(20).explain("executionStats");` · Pipeline: `db.ventas.aggregate([ { $match: { estado: "Pagada" } }, { $group: { _id: "$idcliente", totalVentas: { $sum: "$importe" }, operaciones: { $sum: 1 } } }, { $sort: { totalVentas: -1 } }, { $limit: 10 } ]);` · Referenciado: `db.ejemplo_referenciado.insertOne({ _id: 1, idcliente: 101, fecha_venta: ISODate("2025-06-10"), importe: 850, estado: "Pagada" });` · Desnormalizado: `db.ejemplo_desnormalizado.insertOne({ _id: 1, cliente: { id: 101, nombre: "Ana López", ciudad: "Culiacan" }, fecha_venta: ISODate("2025-06-10"), importe: 850, estado: "Pagada" });` |
| Resultado antes | No aplica |
| Cambio aplicado | Consulta apoyada en el índice compuesto `estado_1_fecha_venta_-1` del Lab 4.3 |
| Resultado después | **Explain:** winningPlan **LIMIT > FETCH > IXSCAN** sobre `estado_1_fecha_venta_-1`; 20 devueltos; **executionTimeMillis 1**; totalKeysExamined 20; totalDocsExamined 20; no hay etapa de ordenamiento en memoria. **Pipeline (10 clientes con más ventas pagadas, mayor a menor):** cliente 833 con 222,923.94 (24 operaciones), 400 con 208,926.84 (26), 1202 con 205,086.46 (22), 538 con 202,689.37 (27), 1221 con 199,153.24 (22), 1558 con 196,586.11 (22), 1209 con 191,761.84 (21) y 1649 con 188,298.83 (operaciones no visibles en la captura); los últimos dos clientes del top 10 no se ven. **Esquemas:** `ejemplo_referenciado` (`_id` 1, `idcliente` 101, `fecha_venta` 2025-06-10, `importe` 850, `estado` Pagada) y `ejemplo_desnormalizado` (`_id` 1, subdocumento `cliente` con `id`, `nombre` y `ciudad`, `fecha_venta`, `importe` 850, `estado` Pagada) |
| Interpretación y conclusión | Diseño **referenciado**: la venta guarda solo `idcliente`, sin duplicar datos del cliente; para mostrar el nombre se necesita un `$lookup` o una segunda consulta. Diseño **desnormalizado**: la venta incrusta los datos del cliente y se lee en una sola consulta, a costa de duplicar datos y de tener que actualizar todas las ventas del cliente si estos cambian. El explain confirma que el índice compuesto sirve a la vez para filtrar por estado y para devolver los resultados ya ordenados por fecha, por lo que solo se leen 20 claves y 20 documentos para devolver 20. La agregación se calculó sobre los documentos con estado Pagada; su tiempo no se capturó. La comparación entre los dos esquemas es conceptual (no se midieron tiempos de lectura) |
| Evidencia (captura) | `evidencias/mg_44_explain_indice_sort.png`, `mg_44_agregacion_top10.png`, `mg_44_esquema_referenciado.png` y `mg_44_esquema_desnormalizado.png` (en esta carpeta) |

---

## Lab 4.5 · Concurrencia controlada

| Elemento | Registro |
|---|---|
| Motor y versión | MongoDB 7.0.48 |
| Fecha / equipo | 17/12/2026 |
| Objetivo de la prueba | Comprobar que `$inc` es atómico cuando dos clientes modifican el mismo documento a la vez |
| Comando o consulta ejecutada | Dos sesiones de mongosh. Sesión 1: `db.inventario.drop(); db.inventario.insertOne({ _id: "prod_01", producto: "Laptop", stock: 100 });` y luego `for (let i = 0; i < 50; i++) { db.inventario.updateOne({ _id: "prod_01" }, { $inc: { stock: -1 } }); }`. Sesión 2: el mismo `for` de 50 decrementos. Verificación: `db.inventario.findOne({ _id: "prod_01" });` |
| Resultado antes | stock: 100 |
| Cambio aplicado | 2 clientes x 50 decrementos de 1 = 100 decrementos en total |
| Resultado después | `{ _id: 'prod_01', producto: 'Laptop', stock: 0 }` |
| Interpretación y conclusión | El stock final es exactamente 0: no se perdió ninguna actualización aunque dos clientes modificaron el mismo documento, porque `$inc` se aplica de forma atómica sobre el documento. Las transacciones con varios documentos requieren un replica set (no probadas aquí) |
| Evidencia (captura) | PDF pág. 14 |

---

## Lab 4.6 · Monitoreo y diagnóstico

| Elemento | Registro |
|---|---|
| Motor y versión | MongoDB 7.0.48 |
| Fecha / equipo | 17/12/2026 |
| Objetivo de la prueba | Obtener métricas, validar la colección y observar operaciones en curso |
| Comando o consulta ejecutada | `db.serverStatus().opcounters;` · `db.serverStatus().mem;` · `db.serverStatus().wiredTiger.cache;` · `db.serverStatus().connections;` · `db.stats();` · `db.runCommand({ validate: "ventas" });` · `db.currentOp({ active: true, secs_running: { $gte: 1 } });` |
| Resultado antes | No se capturó un estado previo |
| Cambio aplicado | Se ejecutaron los comandos de monitoreo |
| Resultado después | **opcounters:** insert 50,000; query 10; update 5; delete 0; getmore 0; command 203. **db.stats():** 50,000 objetos; datos 5.57 MB; almacenamiento 1.64 MB; índices 0.48 MB; sistema de archivos 62.43 GB usados de 1,081.10 GB. **validate:** `test.ventas` válida (`valid: true`), 50,000 registros, 3 índices (`_id_`, `estado_1_fecha_venta_-1`, `idcliente_1`) con 50,000 claves cada uno, sin advertencias, errores, registros corruptos ni entradas de índice faltantes o sobrantes. **currentOp:** la única operación activa con 1 segundo o más fue una conexión de monitoreo de mongosh (`hello` en `admin.$cmd`, 2 s en ejecución, host `0c3f81357aec:27017`) |
| Interpretación y conclusión | La colección está íntegra. En la captura de `currentOp` no aparece una consulta lenta de aplicación, solo la operación `hello` de una conexión abierta, por lo que esa captura no muestra la detección de una consulta lenta simulada. No se capturaron las salidas de `mem`, `wiredTiger.cache` ni `connections` |
| Evidencia (captura) | PDF págs. 8, 14 y 15 |

---

## Lab 4.7 · Respaldo y restauración

| Elemento | Registro |
|---|---|
| Motor y versión | MongoDB 7.0.48 |
| Fecha / equipo | 17/12/2026 |
| Objetivo de la prueba | Respaldar con `mongodump` y comprobar la restauración en otra base |
| Comando o consulta ejecutada | `powershell -ExecutionPolicy Bypass -File .\respaldo_mongo.ps1` (ver `respaldos/respaldo_mongo.ps1`); restauración con `mongorestore --nsFrom="BDventas.*" --nsTo="BDventas_prueba.*"` (ver `respaldos/restaurar_prueba.md`) |
| Resultado antes | Sin respaldo |
| Cambio aplicado | `mongodump --db BDventas` |
| Resultado después | **Respaldo 1** `[20261217_222414] EXITO`: 0.42 s, código 0, 1,141.72 KB; contenía `BDventas.ventas` con 10,000 documentos y `ejemplo_referenciado` con 1. Restauración de ese respaldo: 10,001 documentos restaurados con 0 fallos; `countDocuments()` en `BDventas_prueba` devolvió **10000**. **Respaldo 2** `[20261217_225800] EXITO`: 0.52 s, código 0, 5,706.63 KB; `BDventas.ventas` con **50,000** documentos y `ejemplo_referenciado` con 1. **Respaldo 3** `[20261217_230049] EXITO`: 0.58 s, código 0, **Documentos: 50001**, con el script actualizado que suma los documentos que informa `mongodump` |
| Interpretación y conclusión | El procedimiento de respaldo y restauración funciona y el conteo restaurado coincide con lo respaldado (primer respaldo). El primer respaldo solo contenía los 10,000 documentos de las pruebas de escritura porque los 50,000 estaban en `test`; después de ajustar las bases, los respaldos 2 y 3 ya incluyen los 50,000 documentos de `BDventas.ventas` (50,001 con el ejemplo). En el segundo intento se crearon además los índices `idcliente_1` y `estado_1_fecha_venta_-1` en `BDventas.ventas` antes del respaldo. La restauración de los respaldos 2 y 3 no aparece en las capturas; la del primero informó que no había índices que restaurar en `BDventas.ventas` |
| Evidencia (captura) | PDF págs. 15 y 16 (respaldo 1 y su restauración); `evidencias/mg_47_respaldo_50000_docs.png` (respaldos 2 y 3, en esta carpeta) |
