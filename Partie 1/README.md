# Partie 1 — Gestion des utilisateurs et sécurité

## 1. Création des utilisateurs et des groupes

Création des trois groupes correspondant aux services de l'entreprise :

```bash
sudo groupadd dev
sudo groupadd rh
sudo groupadd infra
```

Vérification avec `cat /etc/group` :

![Vérification des groupes dev, rh, infra](assets/groupes-verification.png)

Création des 5 utilisateurs avec leur groupe principal respectif, puis attribution des mots de passe :

```bash
sudo useradd -m -g dev -s /bin/bash alice
sudo useradd -m -g dev -s /bin/bash bob
sudo useradd -m -g rh -s /bin/bash carol
sudo useradd -m -g infra -s /bin/bash cyril
sudo useradd -m -g rh -s /bin/rbash celine

sudo passwd alice
sudo passwd bob
sudo passwd carol
sudo passwd cyril
sudo passwd celine
```

Vérification dans `/etc/passwd` :

![Création des utilisateurs et vérification](assets/creation-utilisateurs.png)

| Utilisateur | Groupe principal | Shell        |
|-------------|-----------------|--------------|
| alice       | dev             | `/bin/bash`  |
| bob         | dev             | `/bin/bash`  |
| carol       | rh              | `/bin/bash`  |
| cyril       | infra           | `/bin/bash`  |
| celine      | rh              | `/bin/rbash` |

---

## 2. Permissions sur les répertoires (moindre privilège)

Création des répertoires sous `/srv/` avec les permissions appropriées pour illustrer le principe de moindre privilège :

```bash
sudo mkdir -p /srv/dev /srv/rh /srv/infra /srv/commun

sudo chown root:dev /srv/dev
sudo chown root:rh /srv/rh
sudo chown root:infra /srv/infra

sudo chmod 770 /srv/dev
sudo chmod 770 /srv/rh
sudo chmod 770 /srv/infra
sudo chmod 755 /srv/commun
```

Vérification avec `ls -la /srv/` :

![Création des répertoires et permissions](assets/creation-repertoires-permissions.png)

| Répertoire    | Propriétaire | Groupe | Permissions |
|---------------|-------------|--------|-------------|
| `/srv/dev`    | root        | dev    | `drwxrwx---` (770) |
| `/srv/rh`     | root        | rh     | `drwxrwx---` (770) |
| `/srv/infra`  | root        | infra  | `drwxrwx---` (770) |
| `/srv/commun` | root        | root   | `drwxr-xr-x` (755) |

### Test des permissions — alice (groupe dev)

Alice peut accéder et écrire dans `/srv/dev`, mais n'a **pas accès** à `/srv/rh` :

```bash
su - alice
ls /srv/dev          # OK
touch /srv/dev/test.txt  # OK
ls /srv/rh           # Permission denied
```

![Test permissions alice](assets/test-permissions-alice.png)

### Test des permissions — carol (groupe rh)

Carol peut accéder et écrire dans `/srv/rh`, mais n'a **pas accès** à `/srv/dev` :

```bash
su - carol
ls /srv/rh           # OK
touch /srv/rh/test.txt   # OK
ls /srv/dev          # Permission denied
```

![Test permissions carol](assets/test-permissions-carol.png)

---

## 3. Utilisateur avec shell restreint

Création de l'utilisateur `celine` avec un shell restreint (`rbash`) :

```bash
sudo useradd -m -g rh -s /bin/rbash celine
sudo passwd celine
```

![Création de celine avec rbash](assets/creation-celine-rbash.png)

Vérification dans `/etc/passwd` que le shell est bien `/bin/rbash` :

![Vérification shell rbash de celine](assets/verification-celine-rbash.png)

### Test du shell restreint

Le shell `rbash` empêche celine de :
- Changer de répertoire (`cd` interdit)
- Exécuter des commandes avec un chemin absolu (`/bin/bash` interdit)

```bash
su - celine
cd /tmp              # -rbash: cd: restricted
/bin/bash            # -rbash: restricted: cannot specify '/' in command names
```

![Test des restrictions rbash sur celine](assets/test-rbash-celine.png)

---

## 4. Script d'ajout automatique d'utilisateur

> Le script est disponible dans [`scripts/adduser_custom.sh`](scripts/adduser_custom.sh).

Script Bash permettant d'automatiser la création d'utilisateurs avec mot de passe et groupe :

```bash
#!/bin/bash

if [ $# -ne 3 ]; then
    echo "Usage: $0 <username> <group> <password>"
    exit 1
fi

USERNAME=$1
GROUP=$2
PASSWORD=$3

if ! getent group "$GROUP" > /dev/null 2>&1; then
    echo "Erreur : le groupe '$GROUP' n'existe pas."
    exit 1
fi

useradd -m -g "$GROUP" -s /bin/bash "$USERNAME"
echo "$USERNAME:$PASSWORD" | chpasswd
echo "Utilisateur '$USERNAME' créé dans le groupe '$GROUP'."
```

Déploiement et test :

```bash
sudo nano /usr/local/bin/adduser_custom.sh
sudo chmod +x /usr/local/bin/adduser_custom.sh
sudo adduser_custom.sh testuser dev Test123!
grep testuser /etc/passwd
```

![Test du script adduser_custom.sh](assets/script-adduser-custom.png)

---

## 5. Droits en lecture seule

Le répertoire `/srv/commun` est configuré en `755` : tous les utilisateurs peuvent **lire** son contenu, mais seul `root` peut y **écrire**. Cela garantit un accès en lecture seule pour les utilisateurs non privilégiés :

```bash
su - alice
ls /srv/commun           # OK — lecture autorisée
touch /srv/commun/test   # Permission denied — écriture interdite
```

De même, les répertoires des autres groupes (`/srv/rh`, `/srv/dev`, `/srv/infra`) sont en `770` : les utilisateurs n'appartenant pas au groupe concerné n'ont **aucun accès** (ni lecture, ni écriture).

---

## 6. Politiques de mot de passe

### 6.1 Installation de `libpam-pwquality`

```bash
sudo apt install -y libpam-pwquality
```

![Installation de libpam-pwquality](assets/install-libpam-pwquality.png)

### 6.2 Configuration de `/etc/security/pwquality.conf`

Paramètres de complexité des mots de passe :

```
minlen = 12
minclass = 3
maxrepeat = 3
```

- **minlen = 12** : longueur minimale de 12 caractères
- **minclass = 3** : au moins 3 classes de caractères (majuscules, minuscules, chiffres, spéciaux)
- **maxrepeat = 3** : maximum 3 caractères identiques consécutifs

![Configuration pwquality.conf](assets/config-pwquality.png)

### 6.3 Configuration de `/etc/login.defs`

Paramètres de vieillissement des mots de passe pour les nouveaux utilisateurs :

```
PASS_MAX_DAYS   90
PASS_MIN_DAYS   1
PASS_WARN_AGE   7
```

- **PASS_MAX_DAYS = 90** : expiration du mot de passe après 90 jours
- **PASS_MIN_DAYS = 1** : 1 jour minimum entre deux changements
- **PASS_WARN_AGE = 7** : avertissement 7 jours avant expiration

![Configuration login.defs](assets/config-login-defs.png)

### 6.4 Application avec `chage` sur les utilisateurs existants

Les paramètres de `login.defs` ne s'appliquent qu'aux **nouveaux** utilisateurs. Pour les utilisateurs existants, on utilise `chage` :

```bash
sudo chage -M 90 -m 1 -W 7 alice
sudo chage -M 90 -m 1 -W 7 bob
sudo chage -M 90 -m 1 -W 7 carol
sudo chage -M 90 -m 1 -W 7 cyril
sudo chage -M 90 -m 1 -W 7 celine
```

Vérification sur alice avec `sudo chage -l alice` :

| Paramètre                              | Valeur         |
|----------------------------------------|----------------|
| Last password change                   | Apr 13, 2026   |
| Password expires                       | Jul 12, 2026   |
| Minimum number of days between changes | 1              |
| Maximum number of days between changes | 90             |
| Number of days of warning before expiry| 7              |

![Application de chage et vérification](assets/chage-politique-mdp.png)

---

## Snapshot VirtualBox

Snapshot de la VM pris à la fin de la Partie 1 (`partie1-done`) avant de passer à la Partie 2. Cela permet de revenir à un état stable en cas de problème dans les étapes suivantes.

![Snapshot VirtualBox partie1-done](assets/snapshot-partie1.png)
