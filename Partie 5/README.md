# Partie 5 — Monitoring et scripts système

## 1. Script de monitoring système

> Le script est disponible dans [`scripts/monitoring.sh`](scripts/monitoring.sh).

### 1.1 Création du script `monitoring.sh`

Script Bash qui affiche un tableau de bord complet de l'état du système : hostname, noyau, CPU, RAM, swap, espace disque sur toutes les partitions, et alertes automatiques :

```bash
sudo nano /usr/local/bin/monitoring.sh
sudo chmod +x /usr/local/bin/monitoring.sh
```

Contenu du script :

```bash
#!/bin/bash

echo "========================================"
echo "       MONITORING SYSTÈME"
echo "========================================"
echo ""

# Nom de la machine
echo "Hostname        : $(hostname)"

# Version du noyau
echo "Noyau           : $(uname -r)"

# CPU
CPU=$(top -bn1 | grep "Cpu(s)" | awk '{print $2}' | cut -d'%' -f1)
echo "CPU utilisé     : ${CPU}%"

# Mémoire
RAM_TOTAL=$(free -m | awk '/Mem:/ {print $2}')
RAM_USED=$(free -m | awk '/Mem:/ {print $3}')
RAM_PCT=$(awk "BEGIN {printf \"%.0f\", ($RAM_USED/$RAM_TOTAL)*100}")
echo "RAM             : ${RAM_USED}Mo / ${RAM_TOTAL}Mo (${RAM_PCT}%)"

# Swap
SWAP_TOTAL=$(free -m | awk '/Swap:/ {print $2}')
SWAP_USED=$(free -m | awk '/Swap:/ {print $3}')
if [ "$SWAP_TOTAL" -gt 0 ]; then
    SWAP_PCT=$(awk "BEGIN {printf \"%.0f\", ($SWAP_USED/$SWAP_TOTAL)*100}")
else
    SWAP_PCT=0
fi
echo "Swap            : ${SWAP_USED}Mo / ${SWAP_TOTAL}Mo (${SWAP_PCT}%)"

# Disques
echo ""
echo "=== Espace disque ==="
df -h | grep -v tmpfs | grep -v udev | tail -n +2 | while read line; do
    PARTITION=$(echo $line | awk '{print $1}')
    SIZE=$(echo $line | awk '{print $2}')
    USED=$(echo $line | awk '{print $3}')
    PCT=$(echo $line | awk '{print $5}' | tr -d '%')
    MOUNT=$(echo $line | awk '{print $6}')
    echo "  $MOUNT ($PARTITION) : $USED / $SIZE (${PCT}%)"
done

# Alertes
echo ""
echo "=== Alertes ==="
ALERTE=0

if [ "$SWAP_TOTAL" -gt 0 ] && [ "$SWAP_PCT" -gt 50 ]; then
    echo "  ⚠️  SWAP > 50% : ${SWAP_PCT}% utilisé !"
    ALERTE=1
fi

df -h | grep -v tmpfs | grep -v udev | tail -n +2 | while read line; do
    PCT=$(echo $line | awk '{print $5}' | tr -d '%')
    MOUNT=$(echo $line | awk '{print $6}')
    if [ "$PCT" -gt 80 ]; then
        echo "  ⚠️  DISQUE $MOUNT > 80% : ${PCT}% utilisé !"
        ALERTE=1
    fi
done

if [ "$ALERTE" -eq 0 ]; then
    echo "  ✅ Aucune alerte"
fi

echo ""
echo "========================================"
```

**Informations affichées :**

- **Hostname** : nom de la machine (`hostname`)
- **Noyau** : version du kernel (`uname -r`)
- **CPU** : pourcentage d'utilisation via `top`
- **RAM** : mémoire utilisée / totale en Mo avec pourcentage (`free -m`)
- **Swap** : swap utilisé / total en Mo avec pourcentage
- **Espace disque** : toutes les partitions (hors `tmpfs` et `udev`) avec `df -h`

**Alertes automatiques :**

- **Swap > 50%** : alerte si l'utilisation du swap dépasse 50%
- **Disque > 80%** : alerte si une partition dépasse 80% d'occupation

### 1.2 Exécution et résultat

```bash
sudo /usr/local/bin/monitoring.sh
```

![Exécution de monitoring.sh](assets/execution-monitoring.png)

| Métrique        | Valeur                                            |
|-----------------|---------------------------------------------------|
| Hostname        | `debian-tp6`                                      |
| Noyau           | `6.12.74+deb13+1-amd64`                          |
| CPU             | 0.0%                                              |
| RAM             | 394Mo / 1973Mo (20%)                              |
| Swap            | 0Mo / 984Mo (0%)                                  |
| `/`             | 1.2G / 6.9G (18%)                                |
| `/tmp`          | 344K / 552M (1%)                                  |
| `/var`          | 388M / 2.0G (21%)                                |
| `/home`         | 2.2M / 9.2G (1%)                                 |
| `/mnt/lvm_data` | 284K / 1.5G (1%)                                 |
| Alertes         | ✅ Aucune alerte                                  |

---

## 2. Script menu d'administration

> Le script est disponible dans [`scripts/menu.sh`](scripts/menu.sh).

### 2.1 Création du script `menu.sh`

Script interactif qui centralise tous les scripts des parties précédentes dans un menu unique avec boucle jusqu'au choix `0` :

```bash
sudo nano /usr/local/bin/menu.sh
sudo chmod +x /usr/local/bin/menu.sh
```

Contenu du script :

```bash
#!/bin/bash

while true; do
    echo ""
    echo "========================================"
    echo "         MENU ADMINISTRATION"
    echo "========================================"
    echo "  1) Monitoring système"
    echo "  2) Sauvegarde tar /home"
    echo "  3) Sauvegarde rsync /home"
    echo "  4) Restaurer une archive"
    echo "  5) Vérification espace LVM"
    echo "  6) Rapport fail2ban"
    echo "  7) Vérifier logs SSH (dernières tentatives)"
    echo "  0) Quitter"
    echo "========================================"
    read -p "Choix : " CHOIX

    case $CHOIX in
        1) /usr/local/bin/monitoring.sh ;;
        2) sudo /usr/local/bin/backup_home.sh ;;
        3) sudo /usr/local/bin/backup_rsync.sh ;;
        4) sudo /usr/local/bin/restore_home.sh ;;
        5) sudo /usr/local/bin/lvm_check.sh ;;
        6) sudo /usr/local/bin/fail2ban_report.sh ;;
        7) sudo journalctl -u ssh.service --since "1 hour ago" | grep -E "Failed|Invalid|Accepted" | tail -20 ;;
        0) echo "Au revoir !"; exit 0 ;;
        *) echo "Choix invalide." ;;
    esac
done
```

**7 actions disponibles :**

| Option | Action                              | Script appelé                        |
|--------|-------------------------------------|--------------------------------------|
| 1      | Monitoring système                  | `monitoring.sh`                      |
| 2      | Sauvegarde tar `/home`              | `backup_home.sh` (Partie 3)         |
| 3      | Sauvegarde rsync `/home`            | `backup_rsync.sh` (Partie 3)        |
| 4      | Restaurer une archive               | `restore_home.sh` (Partie 3)        |
| 5      | Vérification espace LVM             | `lvm_check.sh` (Partie 2)           |
| 6      | Rapport fail2ban                    | `fail2ban_report.sh` (Partie 4)     |
| 7      | Logs SSH (dernières tentatives)     | `journalctl -u ssh.service`         |
| 0      | Quitter                             | `exit 0`                             |

### 2.2 Affichage du menu

```bash
sudo /usr/local/bin/menu.sh
```

![Affichage initial du menu d'administration](assets/menu-affichage.png)

Le menu s'affiche avec les 7 options et la boucle attend la saisie de l'utilisateur.

### 2.3 Option 7 — Logs SSH + Option 1 — Monitoring

Enchaînement de deux actions depuis le menu :

- **Choix 7** : affiche les dernières tentatives SSH (Failed/Invalid/Accepted) via `journalctl`
- **Choix 1** : exécute `monitoring.sh` directement depuis le menu

![Menu option 7 (logs SSH) puis option 1 (monitoring)](assets/menu-option7-option1.png)

Les logs SSH montrent les tentatives échouées avec `fakeuser` depuis `::1` (simulation brute force de la Partie 4). Le monitoring via le menu produit le même résultat que l'exécution directe du script.

### 2.4 Option 0 — Quitter et gestion des erreurs

- **Choix 8** : le menu affiche « Choix invalide. » et reboucle
- **Choix 0** : le menu affiche « Au revoir ! » et se termine proprement

![Menu option invalide puis option 0 (quitter)](assets/menu-option0-quitter.png)

---

## 3. Snapshot VirtualBox

Comme pour les parties précédentes, un snapshot de la VM a été pris à la fin de la Partie 5 (`partie5-done`) afin de pouvoir revenir à un état stable.

![Snapshot VirtualBox partie5-done](assets/snapshot-partie5.png)
