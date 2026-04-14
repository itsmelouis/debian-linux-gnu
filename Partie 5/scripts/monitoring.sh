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
