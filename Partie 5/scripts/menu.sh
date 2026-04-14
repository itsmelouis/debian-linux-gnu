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
