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
