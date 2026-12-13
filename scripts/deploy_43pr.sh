#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="/home/charles/Projects/Personal/Admin_OS/test-configs/43PR-dotfiles"
SRC="$REPO_DIR/.config"
CONFIG_DIR="/home/charles/.config"

echo "=== Déploiement de la configuration 43PR (Mode Vanilla) ==="

# 1. Vérification de sécurité : présence du backup
if [ ! -d "/home/charles/Projects/Personal/Admin_OS/backups/latest" ]; then
    echo "ERREUR : Aucune sauvegarde trouvée dans Admin_OS/backups/latest ! Déploiement interrompu." >&2
    exit 1
fi

# 2. Fermeture des processus d'interface existants (Illogical Impulse / end-4)
echo "Arrêt des composants graphiques actuels (Quickshell, etc.)..."
killall qs quickshell 2>/dev/null || true
sleep 1

# 3. Nettoyage des dossiers cibles pour éviter tout conflit résiduel
echo "Nettoyage et remplacement par les fichiers vanilla 43PR..."
TARGET_DIRS=(
    "43pr"
    "hypr"
    "quickshell"
    "kitty"
    "matugen"
    "rofi"
    "cava"
    "fastfetch"
    "btop"
    "gtk-3.0"
    "gtk-4.0"
    "nwg-look"
    "spicetify"
    "xed"
)

for dir in "${TARGET_DIRS[@]}"; do
    rm -rf "$CONFIG_DIR/$dir"
    if [ -d "$SRC/$dir" ]; then
        cp -a "$SRC/$dir" "$CONFIG_DIR/"
        echo "  -> Déployé : ~/.config/$dir"
    fi
done

# Copie de starship.toml
if [ -f "$SRC/starship.toml" ]; then
    cp -a "$SRC/starship.toml" "$CONFIG_DIR/starship.toml"
    echo "  -> Déployé : ~/.config/starship.toml"
fi

# Remplacement de ~/.zshrc par la version vanilla 43PR
if [ -f "$SRC/.zshrc" ]; then
    cp -a "$SRC/.zshrc" "/home/charles/.zshrc"
    echo "  -> Déployé : ~/.zshrc (vanilla 43PR)"
fi

# 4. Attribution des permissions d'exécution
echo "Configuration des droits d'exécution..."
find "$CONFIG_DIR/43pr" "$CONFIG_DIR/hypr" -type f \( -name "*.sh" -o -name "*.py" \) -exec chmod +x {} \; 2>/dev/null || true

# 5. Préparation du fond d'écran par défaut
echo "Copie du fond d'écran officiel..."
mkdir -p "/home/charles/Pictures/Wallpapers"
if [ -f "$REPO_DIR/wallhaven-k8jvm7.jpg" ]; then
    cp -n "$REPO_DIR/wallhaven-k8jvm7.jpg" "/home/charles/Pictures/Wallpapers/wallhaven-k8jvm7.jpg" || cp "$REPO_DIR/wallhaven-k8jvm7.jpg" "/home/charles/Pictures/Wallpapers/wallhaven-k8jvm7.jpg"
fi

# 6. Génération initiale du thème (Matugen / 43PR)
echo "Génération initiale du thème..."
python3 "$CONFIG_DIR/43pr/bin/theme.py" wallpaper "/home/charles/Pictures/Wallpapers/wallhaven-k8jvm7.jpg" || true
python3 "$CONFIG_DIR/43pr/bin/theme.py" apply || true

echo ""
echo "=== Déploiement 43PR terminé avec succès (100% Vanilla) ! ==="
echo "Pour démarrer la nouvelle session :"
echo "  - Dans Hyprland : appuyez sur Ctrl+Super+Q ou déconnectez-vous et reconnectez-vous via votre display manager."
echo "  - Ou rechargez immédiatement : hyprctl reload"
echo ""
echo "Pour revenir en arrière à tout moment :"
echo "  ~/Projects/Personal/Admin_OS/scripts/rollback_hyprland.sh"
