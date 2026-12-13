#!/usr/bin/env bash
set -euo pipefail

SAVED_DIR="/home/charles/Projects/Personal/Admin_OS/test-configs/saved_43pr"
CONFIG_DIR="/home/charles/.config"

echo "=== Restauration de la configuration 43PR (Sauvegardée) ==="

killall qs quickshell 2>/dev/null || true
sleep 1

for dir in 43pr hypr quickshell kitty matugen rofi; do
    if [ -d "$SAVED_DIR/$dir" ]; then
        rm -rf "$CONFIG_DIR/$dir"
        cp -a "$SAVED_DIR/$dir" "$CONFIG_DIR/"
        echo "  -> Déployé : ~/.config/$dir"
    fi
done

if [ -d "$SAVED_DIR/state" ]; then
    mkdir -p "$CONFIG_DIR/quickshell/state"
    cp -a "$SAVED_DIR/state/"* "$CONFIG_DIR/quickshell/state/" 2>/dev/null || true
fi

# Droits d'exécution
find "$CONFIG_DIR/43pr" "$CONFIG_DIR/hypr" -type f \( -name "*.sh" -o -name "*.py" \) -exec chmod +x {} \; 2>/dev/null || true

# Wallpaper daemon et quickshell
if ! pgrep -x "awww-daemon" >/dev/null; then
    mkdir -p "$HOME/.cache/awww"
    nohup awww-daemon >/dev/null 2>&1 &
    sleep 0.5
fi
awww img "$HOME/Pictures/Wallpapers/wallhaven-k8jvm7.jpg" 2>/dev/null || true

nohup env QSG_RENDER_LOOP=basic QS_ICON_THEME=Papirus qs >/dev/null 2>&1 &

hyprctl reload
echo "=== 43PR restauré avec succès ! ==="
