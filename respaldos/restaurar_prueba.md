# Respaldo y restauración de prueba (LAB 4.7)

Entorno: Windows 10, PowerShell, Docker Desktop; contenedores `pg_practica` (PostgreSQL 16.15) y `mongo_practica` (MongoDB 7.0.48). Pruebas del 17/12/2026. Evidencia: `evidencias/Capturas-Prueba-De-datos-locales.pdf` (págs. 6, 7, 15 y 16).

## Scripts de respaldo
- `respaldo_postgres.ps1`: ejecuta `pg_dump -Fc` dentro del contenedor, copia el `.dump` a `backups\`, borra el temporal y escribe una línea en `historial_respaldos.log` con fecha, duración, código de salida y tamaño (`EXITO` o `ERROR`).
- `respaldo_mongo.ps1`: igual, con `mongodump --db BDventas` y `historial_respaldos_mongo.log`. La versión actual captura la salida de `mongodump` y suma los documentos que informa (`done dumping ... (N documents)`) para registrar `Documentos: N` en el historial.

Ejecución:
```powershell
powershell -ExecutionPolicy Bypass -File .\respaldo_postgres.ps1
powershell -ExecutionPolicy Bypass -File .\respaldo_mongo.ps1
```

## Bitácora de respaldos
| Fecha | Motor | Duración | Código de salida | Tamaño | Ubicación | Restauración probada |
|---|---|---|---|---|---|---|
| 17/12/2026 21:45:40 | PostgreSQL | 2.45 s | 0 | 12,301.53 KB | `backups\BDventas_20261217_214540.dump` | Sí, en `bdventas_prueba`: 970,000 filas |
| 17/12/2026 22:24:14 | MongoDB | 0.42 s | 0 | 1,141.72 KB | `backups_mongo\BDventas_20261217_222414` | Sí, en `BDventas_prueba`: 10,000 documentos en `ventas` |
| 17/12/2026 22:58:00 | MongoDB | 0.52 s | 0 | 5,706.63 KB | `backups_mongo\BDventas_20261217_225800` | No mostrada en las capturas (contiene 50,000 documentos en `ventas` y 1 en `ejemplo_referenciado`) |
| 17/12/2026 23:00:49 | MongoDB | 0.58 s | 0 | no visible | `backups_mongo\BDventas_20261217_230049` | No mostrada en las capturas (`Documentos: 50001`) |

Líneas registradas por los scripts:
```
[20261217_214540] EXITO | Duracion: 2.45s | ExitCode: 0 | Tamano: 12301.53 KB | Archivo: C:\Users\PRIDE MONGOOSE\BD_Final\backups\BDventas_20261217_214540.dump
[20261217_222414] EXITO | Duracion: 0.42s | ExitCode: 0 | Tamano: 1141.72 KB | Ruta: C:\Users\PRIDE MONGOOSE\BD_Final\backups_mongo\BDventas_20261217_222414
[20261217_225800] EXITO | Duracion: 0.52s | ExitCode: 0 | Tamano: 5706.63 KB | Ruta: C:\Users\PRIDE MONGOOSE\BD_Final\backups_mongo\BDventas_20261217_225800
[20261217_230049] EXITO | Duracion: 0.58s | ExitCode: 0 | Documentos: 50001 | Ruta: C:\Users\PRIDE MONGOOSE\BD_Final\backups_mongo\BDventas_20261217_230049
```

## Restauración PostgreSQL
```powershell
docker exec pg_practica psql -U postgres -c "CREATE DATABASE bdventas_prueba;"
docker cp ".\backups\BDventas_20261217_214540.dump" pg_practica:/tmp/restore.dump
docker exec pg_practica pg_restore -U postgres -d bdventas_prueba /tmp/restore.dump
docker exec pg_practica rm /tmp/restore.dump
docker exec pg_practica psql -U postgres -d bdventas_prueba -c "SELECT COUNT(*) AS filas_restauradas FROM Ventas;"
```
Resultado: `970000`. El primer `docker cp` falló porque se usó un nombre de archivo incorrecto (`BD_Final.dump`); se repitió con el nombre real y funcionó.

## Restauración MongoDB
```powershell
$ultimoBackup = (Get-ChildItem .\backups_mongo\BDventas_* -Directory | Sort-Object LastWriteTime -Descending | Select-Object -First 1).FullName
docker cp "$ultimoBackup" mongo_practica:/tmp/restore_mongo
docker exec mongo_practica mongorestore --nsFrom="BDventas.*" --nsTo="BDventas_prueba.*" /tmp/restore_mongo
docker exec mongo_practica rm -rf /tmp/restore_mongo
docker exec mongo_practica mongosh BDventas_prueba --quiet --eval "db.ventas.countDocuments()"
```
Resultado: 10,001 documentos restaurados con 0 fallos y `countDocuments()` = `10000`.

Observación: el primer respaldo de MongoDB tomó la base `BDventas` cuando esta solo tenía los 10,000 documentos de las pruebas de escritura y `ejemplo_referenciado`. Después de dejar los 50,000 documentos en `BDventas.ventas` (y crear sus índices), los respaldos de las 22:58 y las 23:00 ya los incluyen. La restauración mostrada en las capturas corresponde al primer respaldo; los comandos de arriba sirven igual para los siguientes (el resultado esperado sería 50000).

## Programación (conceptual, paso 37)
En el laboratorio los respaldos se ejecutaron manualmente. En Windows se programarían con el Programador de tareas, por ejemplo una tarea diaria a las 02:00 que ejecute ambos scripts con `powershell -ExecutionPolicy Bypass -File ...`.

## Alerta (paso 40)
Cada script escribe `ERROR` con el código de salida en su historial cuando `pg_dump` o `mongodump` fallan. Una alerta real leería esa línea y notificaría por el canal institucional, sin guardar contraseñas en el repositorio. Los scripts no verifican espacio libre.