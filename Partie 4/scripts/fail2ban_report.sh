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
