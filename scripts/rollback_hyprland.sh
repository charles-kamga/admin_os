#!/usr/bin/env bash
set -euo pipefail

BACKUP_SOURCE="${1:-/home/charles/Projects/Personal/Admin_OS/backups/latest}"

if [ ! -d "$BACKUP_SOURCE" ]; then
    echo "Erreur: Le dossier de sauvegarde '$BACKUP_SOURCE' n'existe pas." >&2
    exit 1
fi

echo "=== Restauration de la configuration Hyprland depuis $BACKUP_SOURCE ==="

if [ -t 0 ]; then
    read -rp "Voulez-vous écraser la configuration actuelle par cette sauvegarde ? (o/N) : " confirm
    if [[ ! "$confirm" =~ ^[oOyY]$ ]]; then
        echo "Restauration annulée."
        exit 0
    fi
fi

if [ -d "$BACKUP_SOURCE/.config" ]; then
    echo "Restauration des dossiers dans ~/.config..."
    for item in "$BACKUP_SOURCE/.config/"*; do
        [ -e "$item" ] || continue
        name=$(basename "$item")
        echo "  -> Restauration de ~/.config/$name"
        rm -rf "/home/charles/.config/$name"
        cp -a "$item" "/home/charles/.config/"
    done
fi

if [ -d "$BACKUP_SOURCE/.local/state/quickshell" ]; then
    echo "Restauration de ~/.local/state/quickshell..."
    rm -rf "/home/charles/.local/state/quickshell"
    mkdir -p "/home/charles/.local/state"
    cp -a "$BACKUP_SOURCE/.local/state/quickshell" "/home/charles/.local/state/"
fi

if [ -f "$BACKUP_SOURCE/.zshrc" ]; then
    echo "Restauration de ~/.zshrc..."
    cp -a "$BACKUP_SOURCE/.zshrc" "/home/charles/.zshrc"
fi

echo ""
echo "=== Restauration terminée avec succès ! ==="
echo "Pour recharger Hyprland sans redémarrer : hyprctl reload"
echo "Pour relancer Quickshell : quickshell -p ~/.config/quickshell/ii >/dev/null 2>&1 & disown"
