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
