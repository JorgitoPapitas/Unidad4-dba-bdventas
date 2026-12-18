# Trabajo Unidad IV · Desempeño, Optimización y Monitoreo de Bases de Datos

| Campo | Dato |
|---|---|
| Institución | Facultad de Informática Culiacán · UAS |
| Materia | Gestión de Seguridad y Fundamentos de Bases de Datos |
| Unidad / Actividad | Unidad IV · Desempeño, Optimización y Monitoreo (PostgreSQL y MongoDB) |
| Docente | Fidel Bójorquez Solis |
| Grupo | 4-3 |
| Integrantes | Astorga Meza Jorge Luis · Villalba Nava Ricardo Alonso |
| Motores | PostgreSQL (Docker) y MongoDB Community |
| Modalidad | Equipo de 2 |
| Fecha | 17 de diciembre de 2026 |

## Entorno y versiones
| Componente | Versión (comando) |
|---|---|
| PostgreSQL | 16.15 (Debian 16.15-1.pgdg13+2), contenedor `pg_practica` |
| MongoDB | 7.0.48, contenedor `mongo_practica` (mongosh 2.14.3) |
| Docker | Docker Desktop (versión: ____, comando `docker --version`) |
| Sistema operativo | Windows 10 |
| Herramientas | VS Code (SQLTools y extensión de MongoDB), PowerShell, `psql` y `mongosh` dentro de los contenedores |

## Contenido
- `postgresql/` · `resultados_postgresql.md` (resultados de los labs) y `scripts/` (versiones de referencia)
- `mongodb/` · `resultados_mongodb.md` (resultados de los labs) y `scripts/` (versiones de referencia)
- `monitoreo/monitoreo.md` · métricas, tablero, alertas y reporte de incidente
- `respaldos/` · `respaldo_postgres.ps1`, `respaldo_mongo.ps1`, bitácora y prueba de restauración (`restaurar_prueba.md`)
- `evidencias/Capturas-Prueba-De-datos-locales.pdf` · capturas de todas las pruebas; cada resultado cita la página
- `mongodb/evidencias/` · capturas adicionales del Lab 4.4 y del respaldo de MongoDB con 50,000 documentos

## División del trabajo
| Integrante | Responsabilidad |
|---|---|
| Villalba Nava Ricardo Alonso | PostgreSQL (setup, 4.1, 4.2, 4.3, 4.5, 4.6, 4.7) |
| Astorga Meza Jorge Luis | MongoDB (setup, 4.1, 4.2, 4.3, 4.4, 4.5, 4.6, 4.7) |
| Ambos | `monitoreo/monitoreo.md`, este README y conclusiones |

## Cómo se ejecutó
Las pruebas con capturas se hicieron en VS Code contra dos contenedores Docker: PostgreSQL (`pg_practica`, con SQLTools y `psql`) y MongoDB (`mongo_practica`, con un Playground y `mongosh`). Los resultados de cada lab, con la consulta ejecutada, están en `postgresql/resultados_postgresql.md` y `mongodb/resultados_mongodb.md`.

Las carpetas `postgresql/scripts/` y `mongodb/scripts/` contienen versiones de referencia para reproducir los laboratorios; no son los archivos exactos usados en las capturas.

1. PostgreSQL: `docker exec -it pg_practica psql -U postgres -d bdventas`, o `docker cp postgresql/scripts pg_practica:/tmp/scripts` y luego `\i /tmp/scripts/01_diagnostico.sql` (y así 02, 03, 05). El 04 se hace a mano con dos sesiones.
2. MongoDB: `cd mongodb/scripts` y `mongosh --file 01_diagnostico.js` (y así 02 a 04, 06). El 05 se ejecuta en dos terminales a la vez.
3. Respaldos (PowerShell): `powershell -ExecutionPolicy Bypass -File .\respaldos\respaldo_postgres.ps1` y `...\respaldo_mongo.ps1`.

## Cobertura del proyecto integrador (puntos 41-49)
| Punto | Dónde está la evidencia |
|---|---|
| 41. Datos de prueba y versiones | Setup de ambos motores + tabla de versiones |
| 42. Línea base | Lab 4.1 (ambos) |
| 43. Consulta costosa optimizada | Lab 4.2 (ambos) |
| 44. Índices y costo de escritura | Lab 4.3 (ambos) |
| 45. Agregación MongoDB y esquema | Lab 4.4 MongoDB |
| 46. Concurrencia | Lab 4.5 (ambos) |
| 47. Monitoreo, alertas y tablero | `monitoreo/monitoreo.md` |
| 48. Respaldo y restauración | `respaldos/` + Lab 4.7 |
| 49. Informe con comandos, capturas y conclusiones | Este repositorio |

## Conclusiones generales
- **Índices en lectura:** ayudan cuando el filtro es muy selectivo. En PostgreSQL la consulta por cliente bajó de 19.135 ms a 4.784 ms (75 % menos) y de 8,043 a 559 buffers; en MongoDB los documentos examinados pasaron de 50,000 a 33 (COLLSCAN a IXSCAN).
- **Un índice no siempre conviene:** en PostgreSQL la consulta por estado y rango de un mes devuelve cerca del 2 % de ~970,000 filas y empeoró de 24.898 ms a 36.518 ms, porque el Bitmap Heap Scan visitó casi todos los bloques de la tabla y se perdió el paralelismo del Seq Scan.
- **Costo de escritura:** en PostgreSQL insertar 5,000 filas tardó 15.672 ms sin índices extra, 74.324 ms con 2 índices y 464.788 ms con 4. En MongoDB la prueba (69 ms contra 52 ms) fue inconcluyente por el tamaño del lote y porque se midió una sola vez.
- **Concurrencia:** PostgreSQL mostró la espera por bloqueo de fila (`transactionid`) y detectó el deadlock abortando una transacción; MongoDB mantuvo el stock correcto (100 a 0 con dos clientes) gracias a que `$inc` es atómico.
- **Monitoreo:** en PostgreSQL se usaron `pg_stat_activity`, `pg_stat_database` y `pg_database_size`; en MongoDB `serverStatus`, `db.stats()`, `validate` y `currentOp`. Se proponen alertas de disponibilidad, conexiones, espacio, latencia y fallo de respaldo (ver `monitoreo/monitoreo.md`).
- **Respaldos:** `pg_dump` y `mongodump` funcionaron y se probó la restauración (970,000 filas en PostgreSQL y 10,000 documentos en MongoDB). El primer respaldo de MongoDB tomó una base `BDventas` que aún no tenía los 50,000 documentos; se corrigió y los respaldos posteriores incluyen 50,000 documentos y 1 de ejemplo (50,001 en total).
- **Aprendizaje:** medir antes y después de cada cambio, revisar el plan de ejecución y comprobar en qué base se guardan realmente los datos.

## Notas de la ejecución
- La tabla de PostgreSQL tenía 970,000 filas al restaurar el respaldo (el PDF base pedía 50,000); en MongoDB la colección `test.ventas` tiene 50,000 documentos y `BDventas.ventas` quedó también con 50,000 antes de los últimos respaldos.
- Algunas salidas no aparecen en las capturas y por eso no se reportan: `max_connections`, `shared_buffers`, cache hit ratio y `VACUUM` en PostgreSQL; `mem`, caché de WiredTiger y conexiones, y una consulta lenta visible en `currentOp` en MongoDB. La restauración de los respaldos de MongoDB con 50,000 documentos tampoco aparece en las capturas.
