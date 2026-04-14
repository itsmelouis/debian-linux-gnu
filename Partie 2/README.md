# Partie 2 — Gestion du stockage et LVM

## 1. Ajout des disques virtuels et partitionnement

### 1.1 Vérification des disques ajoutés

Deux disques virtuels de 5 Go chacun (`sdb` et `sdc`) ont été ajoutés dans VirtualBox. Vérification avec `lsblk` :

![Vérification des disques avec lsblk](assets/lsblk-disques-avant-partitions.png)

### 1.2 Partitionnement avec `fdisk`

Création d'une partition primaire sur chaque disque avec `fdisk`, puis changement du type en `8e` (Linux LVM) :

```bash
sudo fdisk /dev/sdb
# n → p → 1 → Entrée → Entrée (partition primaire, tout l'espace)
# t → 8e (Linux LVM)
# w (écriture)

sudo fdisk /dev/sdc
# Même procédure
```

![Partitionnement de sdb et sdc avec fdisk](assets/fdisk-sdb-sdc.png)

### 1.3 Formatage en ext4

Formatage des deux partitions en ext4 :

```bash
sudo mkfs.ext4 /dev/sdb1
sudo mkfs.ext4 /dev/sdc1
```

![Formatage ext4 de sdb1 et sdc1](assets/mkfs-ext4-sdb1-sdc1.png)

### 1.4 Vérification avec `lsblk`

Les partitions `sdb1` et `sdc1` apparaissent correctement :

![lsblk après partitionnement](assets/lsblk-apres-partitions.png)

---

## 2. Montage permanent

### 2.1 Création des points de montage et montage temporaire

```bash
sudo mkdir -p /mnt/disk2
sudo mkdir -p /mnt/disk3
sudo mount /dev/sdb1 /mnt/disk2
sudo mount /dev/sdc1 /mnt/disk3
```

Vérification avec `df -h | grep mnt` :

![Montage temporaire et vérification](assets/montage-temporaire-df.png)

### 2.2 Récupération des UUID avec `blkid`

```bash
sudo blkid /dev/sdb1
sudo blkid /dev/sdc1
```

| Partition | UUID                                   | Type |
|-----------|----------------------------------------|------|
| `/dev/sdb1` | `d9bea17f-30e2-4ff6-86a5-af75c416e837` | ext4 |
| `/dev/sdc1` | `3a8f29fc-991a-4dab-a130-e02f3962733a` | ext4 |

![Récupération des UUID avec blkid](assets/blkid-uuid.png)

### 2.3 Configuration de `/etc/fstab`

Ajout des lignes suivantes dans `/etc/fstab` pour le montage automatique au démarrage :

```bash
sudo nano /etc/fstab
```

```
UUID=d9bea17f-30e2-4ff6-86a5-af75c416e837 /mnt/disk2 ext4 defaults 0 2
UUID=3a8f29fc-991a-4dab-a130-e02f3962733a /mnt/disk3 ext4 defaults 0 2
```

![Contenu de /etc/fstab](assets/fstab-contenu.png)

### 2.4 Validation avec `mount -a`

```bash
mount -a
df -h | grep mnt
```

Le montage est validé sans erreur, les deux disques sont bien montés :

![Validation fstab avec mount -a](assets/montage-permanent-fstab-validation.png)

---

## 3. LVM — Physical Volumes, Volume Group et Logical Volume

### 3.1 Installation de `lvm2`

La commande `pvcreate` n'étant pas disponible sur l'installation minimale de Debian :

![pvcreate command not found](assets/pvcreate-command-not-found.png)

Installation du paquet `lvm2` :

```bash
sudo apt install -y lvm2
```

![Installation de lvm2](assets/install-lvm2.png)

### 3.2 Démontage des partitions et création des PV

La première tentative de `pvcreate` a échoué car les partitions étaient encore montées :

![Erreur pvcreate — partitions montées](assets/pvcreate-erreur-montage.png)

Après démontage et utilisation de `-ff` pour forcer l'écrasement de la signature ext4 :

```bash
sudo umount /mnt/disk2
sudo umount /mnt/disk3
sudo pvcreate -ff /dev/sdb1 /dev/sdc1
```

![pvcreate réussi avec -ff](assets/pvcreate-ff-succes.png)

### 3.3 Création du VG et du LV

```bash
sudo vgcreate vg_data /dev/sdb1 /dev/sdc1
sudo lvcreate -L 1G -n lv_data vg_data
```

Vérification avec `pvs`, `vgs` et `lvs` :

```bash
sudo pvs && sudo vgs && sudo lvs
```

| Commande | Résultat |
|----------|----------|
| `pvs`    | 2 PV dans `vg_data`, ~5 Go chacun |
| `vgs`    | VG `vg_data` : 2 PV, 1 LV, ~9,99 Go total, 8,99 Go libre |
| `lvs`    | LV `lv_data` : 1,00 Go |

![Création PV, VG, LV et vérification](assets/pvcreate-vgcreate-lvcreate-pvs-vgs-lvs.png)

---

## 4. Formatage du LV, montage et fichiers de test

Formatage du volume logique en ext4, montage et création de fichiers de test :

```bash
sudo mkfs.ext4 /dev/vg_data/lv_data
sudo mkdir -p /mnt/lvm_data
sudo mount /dev/vg_data/lv_data /mnt/lvm_data

sudo touch /mnt/lvm_data/fichier1.txt
echo "test intégrité LVM" | sudo tee /mnt/lvm_data/fichier2.txt
```

Vérification :

```bash
ls -l /mnt/lvm_data
df -h /mnt/lvm_data
```

| Fichier        | Taille | Contenu              |
|----------------|--------|----------------------|
| `fichier1.txt` | 0      | (vide)               |
| `fichier2.txt` | 21     | `test intégrité LVM` |

Le volume affiche 974 Mo disponibles, 1% utilisé.

![Formatage LV, montage et fichiers de test](assets/mkfs-lv-montage-fichiers.png)

---

## 5. Redimensionnement du volume logique (+500 Mo)

Extension du LV de 500 Mo supplémentaires, puis redimensionnement du système de fichiers en ligne (sans démontage) :

```bash
sudo lvextend -L +500M /dev/vg_data/lv_data
sudo resize2fs /dev/vg_data/lv_data
```

Vérification :

```bash
df -h /mnt/lvm_data
ls -l /mnt/lvm_data
cat /mnt/lvm_data/fichier2.txt
```

| Paramètre | Avant   | Après   |
|-----------|---------|---------|
| Taille LV | 1,00 Go | 1,49 Go |
| Espace `df -h` | 974 Mo | 1,5 Go |
| Fichiers de test | Présents | Intacts |

Le contenu de `fichier2.txt` est toujours `test intégrité LVM` — **l'intégrité des données est préservée** après le redimensionnement.

![lvextend, resize2fs et vérification](assets/lvextend-resize2fs-verification.png)

---

## 6. Script d'alerte LVM à 80%

> Le script est disponible dans [`scripts/lvm_check.sh`](scripts/lvm_check.sh).

### 6.1 Création du script

Script `/usr/local/bin/lvm_check.sh` qui détecte tous les volumes logiques montés et affiche une alerte si l'utilisation dépasse 80% :

```bash
sudo nano /usr/local/bin/lvm_check.sh
sudo chmod +x /usr/local/bin/lvm_check.sh
```

![Création du script lvm_check.sh](assets/creation-script-lvm-check.png)

Contenu du script :

```bash
#!/bin/bash

echo "=== Vérification espace LVM ==="
echo ""

lvs --noheadings -o lv_name,vg_name,lv_size,data_percent 2>/dev/null | while read lv vg size pct; do
    mountpoint=$(findmnt -n -o TARGET /dev/mapper/${vg}-${lv} 2>/dev/null)

    if [ -n "$mountpoint" ]; then
        used_pct=$(df "$mountpoint" | awk 'NR==2 {print $5}' | tr -d '%')
        echo "LV: $lv | VG: $vg | Monté sur: $mountpoint | Utilisé: ${used_pct}%"

        if [ "$used_pct" -gt 80 ]; then
            echo "  ⚠️  ALERTE : $lv dépasse 80% d'utilisation !"
        fi
    else
        echo "LV: $lv | VG: $vg | Taille: $size | Non monté"
    fi
done
```

### 6.2 Exécution et test

```bash
sudo /usr/local/bin/lvm_check.sh
```

Résultat : `lv_data` est à 1% d'utilisation → **aucune alerte déclenchée** (seuil de 80% non atteint).

![Exécution du script lvm_check.sh](assets/execution-script-lvm-check.png)

---

## 7. Snapshot VirtualBox

Comme pour la Partie 1, un snapshot de la VM a été pris à la fin de la Partie 2 (`partie2-done`) afin de pouvoir revenir à un état stable en cas de problème dans les parties suivantes.

![Snapshot VirtualBox partie2-done](assets/snapshot-partie2.png)
