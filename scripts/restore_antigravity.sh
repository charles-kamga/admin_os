#!/usr/bin/env bash
# restore_antigravity.sh
# Restaure l'état complet d'Antigravity (mémoire, compétences, conversations, auth)
# sur le nouvel OS propre.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_SOURCE="$SCRIPT_DIR/gemini_complete"
TARGET_DIR="$HOME/.gemini"

echo "=== Restauration d'Antigravity vers $TARGET_DIR ==="

if [ ! -d "$BACKUP_SOURCE" ]; then
    echo "ERREUR : Le dossier source $BACKUP_SOURCE n'existe pas !"
    exit 1
fi

mkdir -p "$TARGET_DIR"

echo "[1/2] Copie des fichiers de configuration, mémoire et sessions..."
rsync -avh --progress "$BACKUP_SOURCE/" "$TARGET_DIR/"

echo "[2/2] Restauration du projet Admin_OS..."
mkdir -p "$HOME/Projects/Personal"
if [ -d "$SCRIPT_DIR/Admin_OS" ]; then
    rsync -avh "$SCRIPT_DIR/Admin_OS/" "$HOME/Projects/Personal/Admin_OS/"
fi

echo ""
echo ">>> SUCCÈS : Antigravity est prêt à être lancé ! <<<"
echo "Lancez simplement 'antigravity' dans votre terminal ou votre lanceur."
