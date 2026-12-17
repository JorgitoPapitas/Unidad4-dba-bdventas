#!/bin/bash
# Respaldo MongoDB. Ejecutar desde la raíz del repo: bash respaldos/backup_mongo.sh
export MSYS_NO_PATHCONV=1
CONTENEDOR_MONGO=""      # <-- si MongoDB corre en Docker pon aquí el nombre del contenedor; si es local déjalo vacío (requiere mongodump instalado)
DESTINO="./respaldos"
FECHA=$(date +%Y%m%d_%H%M%S)
ARCHIVO="bdventas_mongo_${FECHA}.archive"
LOG="$DESTINO/bitacora_respaldos.log"
mkdir -p "$DESTINO"

INICIO=$(date +%s)
if [ -n "$CONTENEDOR_MONGO" ]; then
  docker exec "$CONTENEDOR_MONGO" mongodump --db BDventas --archive="/tmp/$ARCHIVO"
  CODIGO=$?
  if [ $CODIGO -eq 0 ]; then docker cp "$CONTENEDOR_MONGO:/tmp/$ARCHIVO" "$DESTINO/$ARCHIVO"; CODIGO=$?; fi
else
  mongodump --db BDventas --archive="$DESTINO/$ARCHIVO"
  CODIGO=$?
fi
FIN=$(date +%s)
TAM=$(du -h "$DESTINO/$ARCHIVO" 2>/dev/null | cut -f1)
echo "$(date '+%F %T') | MongoDB | codigo=$CODIGO | duracion=$((FIN-INICIO))s | tamano=${TAM:-N/A} | archivo=$DESTINO/$ARCHIVO" | tee -a "$LOG"

if [ $CODIGO -ne 0 ]; then echo "ALERTA $(date '+%F %T'): respaldo MongoDB FALLÓ" | tee -a "$LOG"; fi
LIBRE_MB=$(df -m "$DESTINO" | awk 'NR==2{print $4}')
if [ "$LIBRE_MB" -lt 1024 ]; then echo "ALERTA $(date '+%F %T'): espacio libre bajo (${LIBRE_MB} MB)" | tee -a "$LOG"; fi
exit $CODIGO
