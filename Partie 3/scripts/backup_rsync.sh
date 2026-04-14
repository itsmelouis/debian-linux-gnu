#!/bin/bash

SRC="/home"
DEST="/var/backups/backup_rsync"

mkdir -p "$DEST"

rsync -av --delete \
    --exclude="*.tmp" \
    --exclude="*.temp" \
    --exclude="/home/*/.cache" \
    "$SRC/" "$DEST/"

if [ $? -eq 0 ]; then
    echo "[$(date +"%Y%m%d_%H%M%S")] Sauvegarde rsync réussie vers $DEST"
else
    echo "[$(date +"%Y%m%d_%H%M%S")] ERREUR rsync"
    exit 1
fi
