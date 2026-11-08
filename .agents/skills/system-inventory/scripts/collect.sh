#!/usr/bin/env bash
# collect.sh — Script de collecte read-only pour l'inventaire système (Admin_OS)
# Exécution sans risque : aucune modification n'est faite sur le système hôte.

set -euo pipefail

# Déterminer la racine du projet Admin_OS
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORKSPACE_ROOT="$(cd "$SCRIPT_DIR/../../../.." && pwd)"

TIMESTAMP=$(date +%Y%m%d_%H%M%S)
TARGET_DIR="$WORKSPACE_ROOT/inventory/$TIMESTAMP"

mkdir -p "$TARGET_DIR"

echo "=== Démarrage de l'inventaire système dans : $TARGET_DIR ==="

# 1. Gestion des paquets
echo "[1/6] Inventaire des paquets..."
pacman -Qqen > "$TARGET_DIR/pkglist-native.txt" 2>/dev/null || true
pacman -Qqem > "$TARGET_DIR/pkglist-aur.txt" 2>/dev/null || true
if command -v flatpak >/dev/null 2>&1; then
    flatpak list --app --columns=application,version,branch,origin > "$TARGET_DIR/flatpaks.txt" 2>/dev/null || true
fi
grep -v '^[[:space:]]*#' /etc/pacman.conf | grep -v '^[[:space:]]*$' > "$TARGET_DIR/pacman-repos.txt" 2>/dev/null || true

# 2. Fichiers /etc modifiés
echo "[2/6] Détection des fichiers /etc personnalisés..."
pacman -Qii 2>/dev/null | awk '/^MODIFIED/ {print $2}' > "$TARGET_DIR/modified-etc-files.txt" || true

# 3. Services et timers systemd
echo "[3/6] Inventaire des services et timers systemd..."
systemctl list-unit-files --state=enabled --no-pager --no-legend > "$TARGET_DIR/systemd-enabled-system.txt" 2>/dev/null || true
systemctl --user list-unit-files --state=enabled --no-pager --no-legend > "$TARGET_DIR/systemd-enabled-user.txt" 2>/dev/null || true
systemctl list-timers --all --no-pager > "$TARGET_DIR/systemd-timers.txt" 2>/dev/null || true

# 4. Matériel, GPU & Audio
echo "[4/6] Inventaire matériel et pilotes..."
lscpu > "$TARGET_DIR/cpu-info.txt" 2>/dev/null || true
lspci -k > "$TARGET_DIR/lspci-drivers.txt" 2>/dev/null || true
lsusb > "$TARGET_DIR/lsusb-devices.txt" 2>/dev/null || true
if command -v inxi >/dev/null 2>&1; then
    inxi -Fz > "$TARGET_DIR/inxi-full.txt" 2>/dev/null || true
fi
if command -v wpctl >/dev/null 2>&1; then
    wpctl status > "$TARGET_DIR/audio-pipewire.txt" 2>/dev/null || true
fi

# 5. Disques, UUID & Boot
echo "[5/6] Inventaire des disques, partitions et boot EFI..."
lsblk -o NAME,SIZE,FSTYPE,LABEL,UUID,PARTUUID,MOUNTPOINTS > "$TARGET_DIR/lsblk-layout.txt" 2>/dev/null || true
cat /etc/fstab > "$TARGET_DIR/fstab.txt" 2>/dev/null || true
if command -v efibootmgr >/dev/null 2>&1; then
    efibootmgr -v > "$TARGET_DIR/efibootmgr.txt" 2>/dev/null || true
fi

# 6. Environnement utilisateur, Ollama & Tailles
echo "[6/6] Inventaire environnement utilisateur et modèles IA..."
{
    echo "USER: $USER"
    echo "SHELL: $SHELL"
    echo "GROUPS: $(groups)"
} > "$TARGET_DIR/user-env.txt"

if command -v ollama >/dev/null 2>&1; then
    ollama list > "$TARGET_DIR/ollama-models.txt" 2>/dev/null || true
fi

if command -v fc-list >/dev/null 2>&1; then
    fc-list : family | sort -u > "$TARGET_DIR/fonts.txt" 2>/dev/null || true
fi

du -sh ~/Projects ~/Documents ~/Images ~/Vidéos ~/Musique ~/Téléchargements 2>/dev/null > "$TARGET_DIR/home-sizes.txt" || true

# Génération du résumé markdown
NATIVE_COUNT=$(wc -l < "$TARGET_DIR/pkglist-native.txt" 2>/dev/null || echo 0)
AUR_COUNT=$(wc -l < "$TARGET_DIR/pkglist-aur.txt" 2>/dev/null || echo 0)
SERVICES_COUNT=$(wc -l < "$TARGET_DIR/systemd-enabled-system.txt" 2>/dev/null || echo 0)
SERVICES_USER_COUNT=$(wc -l < "$TARGET_DIR/systemd-enabled-user.txt" 2>/dev/null || echo 0)

cat << EOF > "$TARGET_DIR/INVENTORY_SUMMARY.md"
# Synthèse de l'Inventaire Système — $TIMESTAMP

- **Date de collecte** : $(date '+%Y-%m-%d %H:%M:%S')
- **Noyau** : $(uname -r)
- **OS actuel** : $(grep -E '^PRETTY_NAME=' /etc/os-release | cut -d= -f2 | tr -d '"')
- **Paquets natifs explicites** : $NATIVE_COUNT
- **Paquets AUR explicites** : $AUR_COUNT
- **Services systemd activés (système)** : $SERVICES_COUNT
- **Services systemd activés (utilisateur)** : $SERVICES_USER_COUNT

### Fichiers générés :
- \`pkglist-native.txt\` : liste des paquets pacman à réinstaller
- \`pkglist-aur.txt\` : liste des paquets AUR (yay)
- \`systemd-enabled-system.txt\` & \`systemd-enabled-user.txt\` : services à réactiver
- \`lsblk-layout.txt\` : schéma actuel des partitions et UUIDs
- \`fstab.txt\` : points de montage actuels
- \`modified-etc-files.txt\` : configurations modifiées sous /etc à inspecter
- \`ollama-models.txt\` : modèles IA installés
- \`hardware-summary.txt\` & \`lspci-drivers.txt\` : matériel et pilotes
EOF

# Créer un lien symbolique vers le dernier inventaire
ln -sfn "$TIMESTAMP" "$WORKSPACE_ROOT/inventory/latest"

echo "=== Inventaire terminé avec succès dans : $TARGET_DIR ==="
echo "Synthèse disponible dans : $TARGET_DIR/INVENTORY_SUMMARY.md"
