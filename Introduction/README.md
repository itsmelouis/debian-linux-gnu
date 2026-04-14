# Introduction — Mise en place de la VM Debian

## 1. Contexte du projet

Ce projet s'inscrit dans le cadre du **TP n°6 — Shell avancé et scripting** du cours GNU/Linux avancé. L'objectif est de préparer un serveur Linux complet pour une PME/Start-up, en couvrant :

- Gestion sécurisée des utilisateurs et groupes
- Protection réseau via firewall et fail2ban
- Gestion des disques et des sauvegardes
- Automatisation de tâches administratives
- Journalisation et analyse des logs

La VM utilisée est une **Debian 13 (Trixie)** installée sous **VirtualBox** sur Windows 11.

---

## 2. Création de la VM et configuration des disques

### 2.1 Disque principal

La VM est créée avec un disque principal de **20 Go** (`debian-tp6.vdi`) au format VDI :

![Disque principal de 20 Go](assets/disque-principal-20go.png)

### 2.2 Ajout des disques supplémentaires

Pour la Partie 2 (Gestion du stockage et LVM), deux disques virtuels supplémentaires de **5 Go** chacun sont créés au format VDI :

![Création d'un disque supplémentaire de 5 Go](assets/creation-disque-supplementaire.png)

Après création, les trois disques sont visibles dans le Medium Selector de VirtualBox :

| Disque          | Taille | Statut       |
|-----------------|--------|--------------|
| debian-tp6.vdi  | 20 Go  | Attached     |
| disk2.vdi       | 5 Go   | Not Attached |
| disk3.vdi       | 5 Go   | Not Attached |

![Liste des disques virtuels](assets/liste-disques-virtuels.png)

---

## 3. Installation de Debian

### 3.1 Partitionnement du disque principal

L'installation utilise le partitionnement guidé sur le disque `sda` (21.5 Go). Le schéma choisi est **« Guided - use entire disk »** avec des partitions séparées :

![Schéma de partitionnement](assets/installation-schema-partitionnement.png)

Les partitions suivantes sont créées sur `sda` :

| Partition | Type | Usage         |
|-----------|------|---------------|
| #1        | ext4 | `/` (racine)  |
| #5        | ext4 | `/home`       |
| #6        | swap | swap          |
| #7        | ext4 | `/var`        |
| #8        | ext4 | `/tmp`        |

![Confirmation des partitions](assets/installation-partitions-disque.png)

Écriture des modifications sur le disque :

![Écriture des partitions sur le disque](assets/installation-ecriture-partitions.png)

### 3.2 Sélection des logiciels

Lors de l'installation, les composants suivants sont sélectionnés :

- **Debian desktop environment** avec **GNOME**
- **Standard system utilities**

Le serveur SSH et le serveur web ne sont pas installés à cette étape (ils seront configurés manuellement par la suite).

![Sélection des logiciels](assets/installation-selection-logiciels.png)

### 3.3 Installation de GRUB

Le chargeur d'amorçage GRUB est installé sur le disque principal (`/dev/sda`). Les trois disques (sda, sdb, sdc) sont visibles lors de la sélection :

![Confirmation de l'installation de GRUB](assets/installation-grub-confirmation.png)

![Sélection du disque pour GRUB](assets/installation-grub-selection-disque.png)

---

## 4. Premier démarrage

Après l'installation, la VM démarre sur Debian GNU/Linux 13 avec le noyau `6.12.74` :

![Premier démarrage et connexion](assets/premier-demarrage-login.png)

---

## 5. Redirection de port SSH

Pour pouvoir se connecter à la VM depuis le terminal Windows (PowerShell), une règle de redirection de port est configurée dans VirtualBox :

| Nom | Protocole | Port hôte | Port invité |
|-----|-----------|-----------|-------------|
| SSH | TCP       | 2222      | 22          |

![Configuration de la redirection de port SSH](assets/redirection-port-ssh.png)

### Connexion SSH depuis PowerShell

Une fois la redirection configurée et le serveur SSH installé sur la VM, la connexion se fait via :

```bash
ssh -p 2222 louis@127.0.0.1
```

![Connexion SSH à la VM](assets/connexion-ssh.png)

Cette méthode permet de travailler confortablement depuis le terminal Windows tout au long du TP.
