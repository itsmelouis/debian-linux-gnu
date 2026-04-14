# Partie 3 — Sauvegarde et automatisation

## 1. Script de sauvegarde `/home` avec `tar`

> Le script est disponible dans [`scripts/backup_home.sh`](scripts/backup_home.sh).

### 1.1 Création du script `backup_home.sh`

Script Bash qui archive l'intégralité de `/home` avec `tar` en incluant la date et l'heure dans le nom du fichier :

```bash
sudo nano /usr/local/bin/backup_home.sh
sudo chmod +x /usr/local/bin/backup_home.sh
```

Contenu du script :

```bash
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
```

### 1.2 Exécution et vérification

```bash
sudo /usr/local/bin/backup_home.sh
ls -lh /var/backups/home/
```

L'archive `home_20260414_193530.tar.gz` est créée dans `/var/backups/home/` :

![Exécution de backup_home.sh et vérification](assets/execution-backup-home.png)

---

## 2. Sauvegarde incrémentale avec `rsync`

> Le script est disponible dans [`scripts/backup_rsync.sh`](scripts/backup_rsync.sh).

### 2.1 Installation de `rsync`

La commande `rsync` n'étant pas disponible sur l'installation minimale de Debian :

![rsync: command not found](assets/rsync-command-not-found.png)

Installation du paquet :

```bash
sudo apt install -y rsync
```

![Installation de rsync et création du script](assets/install-rsync-creation-script.png)

### 2.2 Création du script `backup_rsync.sh`

Script de sauvegarde incrémentale vers `/var/backups/backup_rsync/` avec exclusion des fichiers temporaires :

```bash
sudo nano /usr/local/bin/backup_rsync.sh
sudo chmod +x /usr/local/bin/backup_rsync.sh
```

Contenu du script :

```bash
#!/bin/bash

BACKUP_DIR="/var/backups/backup_rsync"
DATE=$(date +"%Y%m%d_%H%M%S")

mkdir -p "$BACKUP_DIR"

rsync -av --delete \
    --exclude='*.tmp' \
    --exclude='*.temp' \
    --exclude='.cache' \
    /home/ "$BACKUP_DIR/"

if [ $? -eq 0 ]; then
    echo "[$DATE] Sauvegarde rsync réussie vers $BACKUP_DIR"
else
    echo "[$DATE] ERREUR rsync"
    exit 1
fi
```

- **`-a`** : mode archive (préserve permissions, propriétaires, timestamps)
- **`-v`** : mode verbeux
- **`--delete`** : supprime les fichiers dans la destination qui n'existent plus dans la source
- **`--exclude`** : exclut `*.tmp`, `*.temp` et `.cache`

### 2.3 Exécution et vérification

```bash
sudo /usr/local/bin/backup_rsync.sh
ls -lh /var/backups/backup_rsync/
```

Tous les répertoires utilisateurs sont synchronisés (alice, bob, carol, celine, cyril, louis, testuser) :

![Exécution de backup_rsync.sh et vérification](assets/execution-backup-rsync.png)

| Utilisateur | Groupe   | Synchronisé |
|-------------|----------|-------------|
| alice       | dev      | ✅          |
| bob         | dev      | ✅          |
| carol       | rh       | ✅          |
| celine      | rh       | ✅          |
| cyril       | infra    | ✅          |
| louis       | louis    | ✅          |
| testuser    | dev      | ✅          |

---

## 3. Automatisation avec `cron`

Configuration de `cron` pour exécuter les deux scripts de sauvegarde automatiquement tous les jours à 2h du matin :

```bash
sudo crontab -e
```

Lignes ajoutées dans le crontab root :

```
0 2 * * * /usr/local/bin/backup_home.sh >> /var/log/backup_home.log 2>&1
0 2 * * * /usr/local/bin/backup_rsync.sh >> /var/log/backup_rsync.log 2>&1
```

- **`0 2 * * *`** : tous les jours à 02h00
- **`>> /var/log/…`** : redirection des logs en mode append
- **`2>&1`** : capture des erreurs dans le même fichier de log

Vérification avec `sudo crontab -l` :

![Vérification du crontab avec les deux tâches planifiées](assets/crontab-verification.png)

| Script             | Planification     | Fichier de log              |
|--------------------|-------------------|-----------------------------|
| `backup_home.sh`   | Tous les jours 2h | `/var/log/backup_home.log`  |
| `backup_rsync.sh`  | Tous les jours 2h | `/var/log/backup_rsync.log` |

---

## 4. Script de restauration et vérification

> Le script est disponible dans [`scripts/restore_home.sh`](scripts/restore_home.sh).

### 4.1 Création du script `restore_home.sh`

Script qui récupère automatiquement la dernière archive `tar` et la restaure dans `/tmp/restore_test/`, puis compare le contenu avec l'original :

```bash
sudo nano /usr/local/bin/restore_home.sh
sudo chmod +x /usr/local/bin/restore_home.sh
```

Contenu du script :

```bash
#!/bin/bash

BACKUP_DIR="/var/backups/home"
RESTORE_DIR="/tmp/restore_test"

LATEST=$(ls -t "$BACKUP_DIR"/home_*.tar.gz 2>/dev/null | head -1)

if [ -z "$LATEST" ]; then
    echo "Aucune archive trouvée dans $BACKUP_DIR"
    exit 1
fi

echo "Archive utilisée : $LATEST"

rm -rf "$RESTORE_DIR"
mkdir -p "$RESTORE_DIR"

tar -xzf "$LATEST" -C "$RESTORE_DIR"

echo ""
echo "=== Comparaison original vs restaurée ==="
diff -r /home "$RESTORE_DIR/home" > /dev/null 2>&1

if [ $? -eq 0 ]; then
    echo "✅ Contenu identique"
else
    echo "⚠️  Différences détectées :"
    diff -r /home "$RESTORE_DIR/home"
fi
```

### 4.2 Exécution et comparaison

```bash
sudo /usr/local/bin/restore_home.sh
```

Le script sélectionne automatiquement l'archive la plus récente (`home_20260414_193530.tar.gz`), la restaure dans `/tmp/restore_test/` et exécute `diff -r` pour comparer :

![Exécution de restore_home.sh avec contenu identique](assets/execution-restore-home.png)

Le résultat **« ✅ Contenu identique »** confirme que l'archive est fidèle à l'original — la procédure de sauvegarde et restauration est fonctionnelle.

---

## 5. Snapshot VirtualBox

Comme pour les parties précédentes, un snapshot de la VM a été pris à la fin de la Partie 3 (`partie3-done`) afin de pouvoir revenir à un état stable en cas de problème dans les parties suivantes.

![Snapshot VirtualBox partie3-done](assets/snapshot-partie3.png)
