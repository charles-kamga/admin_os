#!/bin/bash
#
# Script d'installation de la nouvelle sauvegarde incrémentale Antigravity (10 min)
# Sauvegarde les anciens fichiers avec le suffixe .bak.YYYY-MM-DD avant remplacement.
#

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_SUFFIX="bak.$(date +%F_%H-%M-%S)"

mkdir -p "$HOME/.local/bin"
mkdir -p "$HOME/.config/antigravity-backup"
mkdir -p "$HOME/.config/systemd/user"
mkdir -p "$HOME/.cache/antigravity-backup"

echo "1. Sauvegarde des anciens fichiers existants..."
for f in "$HOME/.local/bin/backup_antigravity.sh" \
         "$HOME/.config/systemd/user/antigravity-backup.service" \
         "$HOME/.config/systemd/user/antigravity-backup.timer"; do
    if [[ -f "$f" ]]; then
        cp -a "$f" "${f}.${BACKUP_SUFFIX}"
        echo "   -> Sauvegardé : ${f}.${BACKUP_SUFFIX}"
    fi
done

echo "2. Installation du nouveau script, des exclusions et des unités systemd..."
install -m 755 "$SCRIPT_DIR/backup_antigravity.sh" "$HOME/.local/bin/backup_antigravity.sh"
install -m 644 "$SCRIPT_DIR/antigravity-excludes.txt" "$HOME/.config/antigravity-backup/antigravity-excludes.txt"
install -m 644 "$SCRIPT_DIR/antigravity-backup.service" "$HOME/.config/systemd/user/antigravity-backup.service"
install -m 644 "$SCRIPT_DIR/antigravity-backup.timer" "$HOME/.config/systemd/user/antigravity-backup.timer"

echo "3. Rechargement de systemd --user et activation du timer (10 min)..."
systemctl --user daemon-reload
systemctl --user enable --now antigravity-backup.timer

echo "4. État actuel du timer :"
systemctl --user list-timers antigravity-backup.timer --no-pager

echo ""
echo "Installation terminée. Pour lancer immédiatement la 1re synchronisation du delta (779 Mio) :"
echo "  systemctl --user start antigravity-backup.service"
echo "Suivi des logs en direct :"
echo "  tail -f ~/.cache/antigravity-backup/rclone_sync.log"
