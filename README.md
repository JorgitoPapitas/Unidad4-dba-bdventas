# Trabajo Unidad IV · Desempeño, Optimización y Monitoreo de Bases de Datos

| Campo | Dato |
|---|---|
| Institución | Facultad de Informática Culiacán · UAS |
| Materia | Gestión de Seguridad y Fundamentos de Bases de Datos |
| Unidad / Actividad | Unidad IV · Desempeño, Optimización y Monitoreo (PostgreSQL y MongoDB) |
| Docente | Fidel Bójorquez Solis |
| Grupo | 4-3 |
| Integrantes | Astorga Meza Jorge Luis · ____ (compañero/a) |
| Motores | PostgreSQL (Docker) y MongoDB Community |
| Modalidad | Equipo de 2 |
| Fecha | ____ de diciembre de 2026 |

## Entorno y versiones
| Componente | Versión (comando) |
|---|---|
| PostgreSQL | ____ (`SELECT version();`) |
| MongoDB | ____ (`db.version()`) |
| Docker | ____ (`docker --version`) |
| Sistema operativo | ____ |

## Contenido
- `postgresql/` · scripts, `resultados_postgresql.md` y `evidencias/`
- `mongodb/` · scripts, `resultados_mongodb.md` y `evidencias/`
- `monitoreo/monitoreo.md` · métricas, tablero, alertas y reporte de incidente
- `respaldos/` · scripts de respaldo, bitácora y prueba de restauración

## División del trabajo
| Integrante | Responsabilidad |
|---|---|
| ____ | PostgreSQL (setup, 4.1, 4.2, 4.3, 4.5, 4.6, 4.7) |
| ____ | MongoDB (setup, 4.1, 4.2, 4.3, 4.4, 4.5, 4.6, 4.7) |
| Ambos | `monitoreo/monitoreo.md`, este README y conclusiones |

## Cómo reproducir
1. PostgreSQL: `docker cp postgresql/scripts <contenedor>:/tmp/scripts`, luego `docker exec -it <contenedor> psql -U postgres` y `\i /tmp/scripts/00_setup.sql` (y así 01, 02, 03, 05). El 04 se hace a mano con dos terminales.
2. MongoDB: `cd mongodb/scripts` y `mongosh --file 00_setup.js` (y así 01 a 04, 06). El 05 se ejecuta en dos terminales a la vez.
3. Respaldos: `bash respaldos/backup_pg.sh` y `bash respaldos/backup_mongo.sh`.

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
(Escribe 6-8 líneas con tus datos reales. Incluye: qué mejora lograron los índices —tiempo antes/después—, cuánto aumentó el costo de escritura, diferencias PostgreSQL vs MongoDB —ANALYZE/MVCC vs profiler/$inc atómico—, qué monitorearías y qué alertas dejarías, y el aprendizaje sobre respaldos.)

____
