#!/bin/bash

BACKUP_DIR="/var/backups/home"
RESTORE_DIR="/tmp/restore_test"

# Prendre la dernière archive
ARCHIVE=$(ls -t "$BACKUP_DIR"/home_*.tar.gz | head -1)

if [ -z "$ARCHIVE" ]; then
    echo "Aucune archive trouvée dans $BACKUP_DIR"
    exit 1
fi

echo "Archive utilisée : $ARCHIVE"

# Restaurer dans un dossier temporaire
mkdir -p "$RESTORE_DIR"
tar -xzf "$ARCHIVE" -C "$RESTORE_DIR"

echo ""
echo "=== Comparaison original vs restauré ==="
diff -r /home "$RESTORE_DIR/home" && echo "✅ Contenu identique" || echo "⚠️  Différences détectées"
