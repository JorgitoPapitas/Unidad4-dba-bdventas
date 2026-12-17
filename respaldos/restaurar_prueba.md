# Restauración de prueba (LAB 4.7, paso 39)

Reemplaza `<pg>` por el nombre del contenedor PostgreSQL, `<archivo>` por el respaldo generado
(los nombres salen en `respaldos/bitacora_respaldos.log`).

## PostgreSQL
```bash
docker exec <pg> psql -U postgres -c "CREATE DATABASE bdventas_restore;"
docker cp respaldos/<archivo>.dump <pg>:/tmp/restore.dump
docker exec <pg> pg_restore -U postgres -d bdventas_restore /tmp/restore.dump
docker exec <pg> psql -U postgres -d bdventas_restore -c "SELECT count(*) FROM ventas;"
```
Resultado esperado: 50000. Captura: `postgresql/evidencias/pg_47_restore.png`

## MongoDB
```bash
# local
mongorestore --archive=respaldos/<archivo>.archive --nsFrom "BDventas.*" --nsTo "BDventas_restore.*"
mongosh --quiet --eval 'db.getSiblingDB("BDventas_restore").ventas.countDocuments()'
# Docker: docker cp respaldos/<archivo>.archive <mongo>:/tmp/r.archive
#         docker exec <mongo> mongorestore --archive=/tmp/r.archive --nsFrom "BDventas.*" --nsTo "BDventas_restore.*"
```
Resultado esperado: 50000. Captura: `mongodb/evidencias/mg_47_restore.png`

## Bitácora (completa con tus datos)
| Fecha | Motor | Duración | Código de salida | Tamaño | Ubicación | Restauración probada |
|---|---|---|---|---|---|---|
| ____ | PostgreSQL | ____ | ____ | ____ | respaldos/ | ____ |
| ____ | MongoDB | ____ | ____ | ____ | respaldos/ | ____ |

## Programación (conceptual, paso 37)
No se programó con cron porque se ejecuta manualmente en el laboratorio; ejemplo de cron diario a las 02:00:
`0 2 * * * /ruta/repo/respaldos/backup_pg.sh && /ruta/repo/respaldos/backup_mongo.sh`

## Alerta (paso 40)
Los scripts escriben `ALERTA` en `bitacora_respaldos.log` si el código de salida ≠ 0 o si el espacio libre < 1024 MB.
Para correo/Slack se usaría el mecanismo institucional (sin contraseñas en el repositorio).
