#!/bin/bash
#
# Script d'installation de la synchronisation Cloud optimisée (1h, --bwlimit 1M)
# Sauvegarde les anciens fichiers avec le suffixe .bak.YYYY-MM-DD avant remplacement.
#

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_SUFFIX="bak.$(date +%F_%H-%M-%S)"

mkdir -p "$HOME/.local/bin"
mkdir -p "$HOME/.config/cloud-sync"
mkdir -p "$HOME/.config/systemd/user"
mkdir -p "$HOME/.cache/cloud-sync"

echo "1. Sauvegarde des anciens fichiers existants..."
for f in "$HOME/.local/bin/sync_cloud.sh" \
         "$HOME/.config/systemd/user/cloud-sync.service" \
         "$HOME/.config/systemd/user/cloud-sync.timer"; do
    if [[ -f "$f" ]]; then
        cp -a "$f" "${f}.${BACKUP_SUFFIX}"
        echo "   -> Sauvegardé : ${f}.${BACKUP_SUFFIX}"
    fi
done

echo "2. Installation du nouveau script, des exclusions et des unités systemd..."
install -m 755 "$SCRIPT_DIR/sync_cloud.sh" "$HOME/.local/bin/sync_cloud.sh"
install -m 644 "$SCRIPT_DIR/cloud-excludes.txt" "$HOME/.config/cloud-sync/cloud-excludes.txt"
install -m 644 "$SCRIPT_DIR/cloud-sync.service" "$HOME/.config/systemd/user/cloud-sync.service"
install -m 644 "$SCRIPT_DIR/cloud-sync.timer" "$HOME/.config/systemd/user/cloud-sync.timer"

echo "3. Rechargement de systemd --user et activation du timer (1h)..."
systemctl --user daemon-reload
systemctl --user enable --now cloud-sync.timer

echo "4. État actuel du timer :"
systemctl --user list-timers cloud-sync.timer --no-pager
