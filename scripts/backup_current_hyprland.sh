#!/usr/bin/env bash
set -euo pipefail

TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
BACKUP_DIR="/home/charles/Projects/Personal/Admin_OS/backups/hyprland_backup_${TIMESTAMP}"
TAR_ARCHIVE="/home/charles/Projects/Personal/Admin_OS/backups/hyprland_backup_${TIMESTAMP}.tar.gz"
LATEST_LINK="/home/charles/Projects/Personal/Admin_OS/backups/latest"

echo "=== Sauvegarde de la configuration Hyprland actuelle ==="
mkdir -p "$BACKUP_DIR"

CONFIG_DIRS=(
    "hypr"
    "quickshell"
    "illogical-impulse"
    "matugen"
    "waybar"
    "wlogout"
    "rofi"
    "fuzzel"
    "kitty"
    "foot"
    "gtk-3.0"
    "gtk-4.0"
    "qt5ct"
    "qt6ct"
    "xsettingsd"
)

echo "Copie des configurations depuis ~/.config..."
mkdir -p "$BACKUP_DIR/.config"
for dir in "${CONFIG_DIRS[@]}"; do
    if [ -d "/home/charles/.config/$dir" ]; then
        echo "  -> Sauvegarde de ~/.config/$dir"
        cp -a "/home/charles/.config/$dir" "$BACKUP_DIR/.config/"
    elif [ -f "/home/charles/.config/$dir" ]; then
        echo "  -> Sauvegarde de ~/.config/$dir (fichier)"
        cp -a "/home/charles/.config/$dir" "$BACKUP_DIR/.config/"
    fi
done

if [ -d "/home/charles/.local/state/quickshell" ]; then
    echo "  -> Sauvegarde de ~/.local/state/quickshell"
    mkdir -p "$BACKUP_DIR/.local/state"
    cp -a "/home/charles/.local/state/quickshell" "$BACKUP_DIR/.local/state/"
fi

echo "Création de l'archive tar.gz..."
tar -czf "$TAR_ARCHIVE" -C "$BACKUP_DIR" .

echo "Génération du checksum SHA256..."
sha256sum "$TAR_ARCHIVE" > "${TAR_ARCHIVE}.sha256"

rm -f "$LATEST_LINK"
ln -s "$BACKUP_DIR" "$LATEST_LINK"

echo "=== Sauvegarde terminée avec succès ! ==="
echo "Dossier : $BACKUP_DIR"
echo "Archive : $TAR_ARCHIVE"
echo "Checksum: $(cat "${TAR_ARCHIVE}.sha256")"
