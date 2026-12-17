#!/bin/bash
# Respaldo PostgreSQL (contenedor Docker). Ejecutar desde la raíz del repo: bash respaldos/backup_pg.sh
# Si usas Git Bash en Windows, la siguiente línea evita que convierta rutas /tmp
export MSYS_NO_PATHCONV=1
CONTENEDOR="CAMBIAR_NOMBRE_CONTENEDOR_PG"   # <-- usa el nombre que sale en: docker ps
DESTINO="./respaldos"
FECHA=$(date +%Y%m%d_%H%M%S)
ARCHIVO="bdventas_${FECHA}.dump"
LOG="$DESTINO/bitacora_respaldos.log"
mkdir -p "$DESTINO"

INICIO=$(date +%s)
docker exec "$CONTENEDOR" pg_dump -U postgres -Fc -d bdventas -f "/tmp/$ARCHIVO"
CODIGO=$?
if [ $CODIGO -eq 0 ]; then docker cp "$CONTENEDOR:/tmp/$ARCHIVO" "$DESTINO/$ARCHIVO"; CODIGO=$?; fi
FIN=$(date +%s)
TAM=$(du -h "$DESTINO/$ARCHIVO" 2>/dev/null | cut -f1)
echo "$(date '+%F %T') | PostgreSQL | codigo=$CODIGO | duracion=$((FIN-INICIO))s | tamano=${TAM:-N/A} | archivo=$DESTINO/$ARCHIVO" | tee -a "$LOG"

# Alertas: fallo de respaldo y poco espacio libre (< 1024 MB)
if [ $CODIGO -ne 0 ]; then echo "ALERTA $(date '+%F %T'): respaldo PostgreSQL FALLÓ" | tee -a "$LOG"; fi
LIBRE_MB=$(df -m "$DESTINO" | awk 'NR==2{print $4}')
if [ "$LIBRE_MB" -lt 1024 ]; then echo "ALERTA $(date '+%F %T'): espacio libre bajo (${LIBRE_MB} MB)" | tee -a "$LOG"; fi
exit $CODIGO
