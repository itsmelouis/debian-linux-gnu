#!/bin/bash

BACKUP_DIR="/var/backups/home"
DATE=$(date +"%Y%m%d_%H%M%S")
DEST="$BACKUP_DIR/home_$DATE.tar.gz"

mkdir -p "$BACKUP_DIR"

tar -czf "$DEST" /home

if [ $? -eq 0 ]; then
    echo "[$DATE] Sauvegarde réussie : $DEST"
else
    echo "[$DATE] ERREUR lors de la sauvegarde"
    exit 1
fi
