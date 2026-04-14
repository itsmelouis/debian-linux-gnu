<div align="center">

# debian-linux-gnu

[![Debian](https://img.shields.io/badge/Debian-13%20Trixie-A81D33?style=flat-square&logo=debian)](https://www.debian.org/)
[![VirtualBox](https://img.shields.io/badge/VirtualBox-VM-183A61?style=flat-square&logo=virtualbox)](https://www.virtualbox.org/)
[![Shell](https://img.shields.io/badge/Shell-Bash-4EAA25?style=flat-square&logo=gnubash&logoColor=white)](https://www.gnu.org/software/bash/)

TP n°6 — Shell avancé et scripting · GNU/Linux avancé

Administration complète d'un serveur Debian : utilisateurs, stockage LVM, sauvegardes, firewall, monitoring.

[Introduction](#introduction) • [Partie 1](#partie-1--gestion-des-utilisateurs-et-sécurité) • [Partie 2](#partie-2--gestion-du-stockage-et-lvm) • [Partie 3](#partie-3--sauvegarde-et-automatisation) • [Partie 4](#partie-4--firewall-et-protection-anti-intrusion) • [Partie 5](#partie-5--monitoring-et-scripts-système)

</div>

## Contexte

Mise en place d'un serveur Linux complet pour une PME/Start-up sous **Debian 13 (Trixie)** dans **VirtualBox**, couvrant la gestion des utilisateurs, le stockage, les sauvegardes, la sécurité réseau et le monitoring système.

## Sommaire

### [Introduction](Introduction/)

Mise en place de la VM Debian : création de la machine virtuelle, configuration des disques (20 Go + 2×5 Go), installation de Debian, premier démarrage et redirection du port SSH pour l'accès depuis PowerShell.

### [Partie 1 — Gestion des utilisateurs et sécurité](Partie%201/)

1. Création de 5 utilisateurs et 3 groupes
2. Permissions sur les répertoires (moindre privilège)
3. Utilisateur avec shell restreint (`rbash`)
4. Script d'ajout automatique d'utilisateur
5. Droits en lecture seule
6. Politiques de mot de passe (`pwquality`, `login.defs`, `chage`)

### [Partie 2 — Gestion du stockage et LVM](Partie%202/)

1. Partitionnement de deux disques virtuels en ext4
2. Montage permanent via `/etc/fstab`
3. Création PV, VG et LV de 1 Go
4. Formatage du LV et vérification d'intégrité
5. Redimensionnement du LV (+500 Mo)
6. Script d'alerte si utilisation LVM > 80%

### [Partie 3 — Sauvegarde et automatisation](Partie%203/)

1. Sauvegarde de `/home` avec `tar` (date/heure dans le nom)
2. Sauvegarde incrémentale avec `rsync` (exclusion fichiers temporaires)
3. Automatisation avec `cron` (tous les jours à 2h)
4. Script de restauration et comparaison avec l'original

### [Partie 4 — Firewall et protection anti-intrusion](Partie%204/)

1. Configuration UFW (SSH + HTTP uniquement)
2. Règles par IP et sous-réseau
3. fail2ban (ban après 3 échecs, 10 min)
4. CrowdSec avec scénario SSH
5. Script de rapport fail2ban (IPs bannies)

### [Partie 5 — Monitoring et scripts système](Partie%205/)

1. Script monitoring (hostname, noyau, CPU, RAM, swap, disques)
2. Alertes automatiques (swap > 50%, disque > 80%)
3. Menu d'administration interactif

## Structure du projet

```
.
├── Introduction/          # Setup VM Debian + config disques + SSH
├── Partie 1/              # Utilisateurs, groupes, permissions, mdp
│   └── scripts/           # adduser_custom.sh
├── Partie 2/              # Stockage, LVM, partitions
│   └── scripts/           # lvm_check.sh
├── Partie 3/              # Sauvegardes tar/rsync, cron, restauration
│   └── scripts/           # backup_home.sh, backup_rsync.sh, restore_home.sh
├── Partie 4/              # UFW, fail2ban, CrowdSec
│   └── scripts/           # fail2ban_report.sh
├── Partie 5/              # Monitoring, menu admin
│   └── scripts/           # monitoring.sh, menu.sh
└── Projet.pdf             # Sujet du TP
```

## Auteur

[Louis F.](https://github.com/itsmelouis)
