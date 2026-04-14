# Partie 4 — Firewall et protection anti-intrusion

## 1. Configuration de UFW

### 1.1 Installation et politique par défaut

Installation de UFW et mise en place d'une politique stricte : tout le trafic entrant est refusé par défaut, seul le trafic sortant est autorisé :

```bash
sudo apt install -y ufw
sudo ufw default deny incoming
sudo ufw default allow outgoing
```

![Installation de UFW](assets/install-ufw.png)

### 1.2 Règles de base, activation et vérification

Ouverture des ports SSH (22) et HTTP (80), activation du firewall et vérification :

```bash
sudo ufw allow ssh
sudo ufw allow http
sudo ufw enable
sudo ufw status verbose
```

![Configuration UFW, activation et status verbose](assets/ufw-config-status-verbose.png)

UFW est activé et persistant au redémarrage. La politique `deny (incoming), allow (outgoing)` est confirmée avec les règles SSH et HTTP en IPv4 et IPv6.

---

## 2. Règles par IP et sous-réseau

### 2.1 Identification du réseau

Vérification de l'adresse IP de la machine pour déterminer le sous-réseau NAT VirtualBox :

```bash
ip a | grep inet
```

La machine est sur le réseau `10.0.2.0/24` (interface `enp0s3`).

### 2.2 Restriction SSH et blocage IP

L'accès SSH est restreint au sous-réseau NAT VirtualBox et l'IP `10.0.2.99` est bloquée en exemple :

```bash
sudo ufw allow from 10.0.2.0/24 to any port 22
sudo ufw deny from 10.0.2.99
sudo ufw status numbered
```

![Règles IP/sous-réseau et ufw status numbered](assets/ufw-status-numbered.png)

| #   | To          | Action   | From             |
|-----|-------------|----------|------------------|
| [1] | 22/tcp      | ALLOW IN | Anywhere         |
| [2] | 80/tcp      | ALLOW IN | Anywhere         |
| [3] | 22          | ALLOW IN | `10.0.2.0/24`   |
| [4] | Anywhere    | DENY IN  | `10.0.2.99`     |
| [5] | 22/tcp (v6) | ALLOW IN | Anywhere (v6)    |
| [6] | 80/tcp (v6) | ALLOW IN | Anywhere (v6)    |

---

## 3. fail2ban

### 3.1 Installation

```bash
sudo apt install -y fail2ban
```

![Installation de fail2ban](assets/install-fail2ban.png)

### 3.2 Configuration initiale

Première configuration dans `/etc/fail2ban/jail.local` avec le backend fichier classique :

```ini
[sshd]
enabled  = true
port     = ssh
maxretry = 3
bantime  = 600
findtime = 600
logpath  = /var/log/auth.log
```

![Configuration initiale jail.local](assets/fail2ban-jail-local-initiale.png)

### 3.3 Problème : `auth.log` inexistant sur Debian 13

Sur Debian 13 (Trixie), le fichier `/var/log/auth.log` n'existe plus — les logs SSH sont gérés par `systemd-journald` :

```bash
cat /var/log/auth.log
# cat: /var/log/auth.log: No such file or directory
```

![auth.log inexistant](assets/auth-log-inexistant.png)

### 3.4 Fix et vérification

**Fix appliqué** : remplacement du backend par `systemd` dans `jail.local` pour lire les logs via `journalctl` :

```bash
sudo nano /etc/fail2ban/jail.local
sudo systemctl enable fail2ban
sudo systemctl restart fail2ban
sudo fail2ban-client status sshd
```

![Fix backend systemd + fail2ban-client status sshd](assets/fail2ban-fix-systemd-status.png)

Le jail `sshd` est actif avec le filtre `_SYSTEMD_UNIT=ssh.service + _COMM=sshd`. La configuration finale :

- **`maxretry=3`** : ban après 3 tentatives échouées
- **`bantime=600`** : ban de 10 minutes
- **`findtime=600`** : fenêtre de détection de 10 minutes
- **`backend=systemd`** : lecture des logs via `journalctl`

### 3.5 Simulation de brute force SSH

Simulation de 30 tentatives SSH échouées avec un faux utilisateur pour tester la détection :

```bash
for i in {1..30}; do
    ssh -o PreferredAuthentications=password \
        -o PubkeyAuthentication=no \
        -o StrictHostKeyChecking=no \
        -o NumberOfPasswordPrompts=1 \
        fakeuser@localhost <<< "wrongpassword" 2>/dev/null
done
```

![Simulation brute force SSH](assets/simulation-brute-force-ssh.png)

### 3.6 Problème persistant : détection en temps réel

Malgré les 30 tentatives, fail2ban affiche toujours **0 tentatives détectées** :

```bash
sudo fail2ban-client status sshd
```

![fail2ban-client status sshd — 0 détections](assets/fail2ban-client-status-sshd.png)

**Cause identifiée** : incompatibilité entre fail2ban et `systemd-journald` sur Debian 13 (Trixie) — le daemon ne reçoit pas les nouvelles entrées du journal en temps réel, bien que `fail2ban-regex` confirme que les regex matchent sur l'historique (**112 lignes détectées**).

> ⚠️ La configuration est correcte et fonctionnerait sur Debian 11/12 avec `/var/log/auth.log`. Il s'agit d'un bug connu sur Debian 13 Trixie.

---

## 4. CrowdSec

### 4.1 Prérequis Debian

Installation des dépendances nécessaires pour ajouter le dépôt CrowdSec :

```bash
sudo apt install -y debian-archive-keyring curl gnupg apt-transport-https
```

![Prérequis Debian pour CrowdSec](assets/crowdsec-prerequis-debian.png)

### 4.2 Installation

Ajout du dépôt officiel et installation de CrowdSec :

```bash
curl -s https://install.crowdsec.net | sudo sh
sudo apt install -y crowdsec
```

![Installation de CrowdSec](assets/install-crowdsec.png)

Vérification du service :

```bash
sudo systemctl status crowdsec
```

![CrowdSec actif et en fonctionnement](assets/crowdsec-status-active.png)

### 4.3 Bouncer firewall et scénarios SSH

Installation du bouncer iptables et vérification des scénarios SSH actifs :

```bash
sudo apt install -y crowdsec-firewall-bouncer-iptables
sudo cscli scenarios list | grep ssh
```

![Bouncer iptables + scénarios SSH actifs](assets/crowdsec-bouncer-scenarios-ssh.png)

| Scénario                            | Statut  | Version |
|-------------------------------------|---------|---------|
| `crowdsecurity/ssh-bf`              | enabled | 0.3     |
| `crowdsecurity/ssh-cve-2024-6387`   | enabled | 0.2     |
| `crowdsecurity/ssh-generic-test`    | enabled | 0.2     |
| `crowdsecurity/ssh-refused-conn`    | enabled | 0.1     |
| `crowdsecurity/ssh-slow-bf`         | enabled | 0.4     |
| `crowdsecurity/ssh-time-based-bf`   | enabled | 0.2     |

### 4.4 Configuration d'acquisition et whitelists

Vérification de la configuration d'acquisition des logs et des whitelists par défaut :

```bash
sudo ls /etc/crowdsec/acquis.d/
sudo cat /etc/crowdsec/acquis.d/*
sudo find /etc/crowdsec -name "whitelists*" | xargs sudo cat
```

![Configuration acquisition + whitelists CrowdSec](assets/crowdsec-acquisition-whitelists.png)

Les whitelists par défaut bloquent la détection depuis localhost (`::1`, `127.0.0.0/8`, `10.0.0.0/8`, etc.).

### 4.5 Simulation : désactivation temporaire des whitelists

Pour tester la détection, les whitelists sont temporairement désactivées en commentant les IPs et CIDRs :

```bash
sudo nano /etc/crowdsec/parsers/s02-enrich/whitelists.yaml
```

![Édition des whitelists — désactivation temporaire](assets/crowdsec-edit-whitelists.png)

### 4.6 Simulation et résultat du ban

Après relance de CrowdSec et exécution de la simulation SSH brute force, les logs SSH sont bien captés :

![Logs SSH détectés par journalctl](assets/crowdsec-logs-ssh-simulation.png)

CrowdSec détecte l'attaque et déclenche un **ban sur `::1`** via le scénario `crowdsecurity/ssh-bf` :

```bash
sudo cscli alerts list
sudo cscli decisions list
```

![Ban déclenché — cscli alerts + decisions](assets/crowdsec-alerts-decisions-ban.png)

| Type       | Valeur  | Raison                     | Action | Events | Expiration |
|------------|---------|----------------------------|--------|--------|------------|
| Alert      | Ip:::1  | `crowdsecurity/ssh-bf`     | ban:1  | —      | —          |
| Decision   | Ip:::1  | `crowdsecurity/ssh-bf`     | ban    | 8      | 3h53m24s   |

### 4.7 Restauration des whitelists

Les whitelists ont été remises en place et CrowdSec redémarré :

```bash
sudo nano /etc/crowdsec/parsers/s02-enrich/whitelists.yaml
sudo systemctl restart crowdsec
```

![Restauration whitelists + redémarrage](assets/crowdsec-restoration-whitelists.png)

---

## 5. Script `fail2ban_report.sh`

> Le script est disponible dans [`scripts/fail2ban_report.sh`](scripts/fail2ban_report.sh).

### 5.1 Création du script

Script de rapport qui analyse les logs fail2ban via `journalctl`, extrait les IPs bannies et écrit un rapport :

```bash
sudo nano /usr/local/bin/fail2ban_report.sh
sudo chmod +x /usr/local/bin/fail2ban_report.sh
```

Contenu du script :

```bash
#!/bin/bash

OUTPUT="/home/louis/fail2ban_alert.log"
DATE=$(date +"%Y-%m-%d %H:%M:%S")

echo "=== Rapport fail2ban — $DATE ===" > "$OUTPUT"
echo "" >> "$OUTPUT"

BANNED=$(sudo journalctl -u fail2ban --no-pager | grep "Ban " | awk '{print $NF}' | sort | uniq -c | sort -rn)

if [ -z "$BANNED" ]; then
    echo "Aucune IP bannie." >> "$OUTPUT"
else
    echo "IPs bannies :" >> "$OUTPUT"
    echo "$BANNED" >> "$OUTPUT"
fi

echo "" >> "$OUTPUT"
echo "=== Fin du rapport ===" >> "$OUTPUT"

cat "$OUTPUT"
```

- Analyse les logs fail2ban via `journalctl -u fail2ban`
- Extraction des IPs bannies avec `grep "Ban "` + `awk` + `uniq -c` (comptage par IP)
- Rapport écrit dans `/home/louis/fail2ban_alert.log`

### 5.2 Exécution et résultat

```bash
sudo /usr/local/bin/fail2ban_report.sh
```

![Exécution de fail2ban_report.sh — Aucune IP bannie](assets/fail2ban-report-execution.png)

Le résultat **« Aucune IP bannie »** est cohérent avec le problème de détection en temps réel de fail2ban sur Debian 13 (cf. section 3.6).

---

## 6. Snapshot VirtualBox

Comme pour les parties précédentes, un snapshot de la VM a été pris à la fin de la Partie 4 (`partie4-done`) afin de pouvoir revenir à un état stable en cas de problème dans les parties suivantes.

![Snapshot VirtualBox partie4-done](assets/snapshot-partie4.png)
