#!/usr/bin/env bash
# Script d'installation et de liaison pour AIChat + Modelfiles (darwinx, geek & scribe)
set -euo pipefail

PROJECT_DIR="/home/charles/Projects/Personal/Admin_OS"
AICHAT_SRC_DIR="$PROJECT_DIR/test-configs/aichat"
LOCAL_BIN="$HOME/.local/bin"
USER_AICHAT_CFG="$HOME/.config/aichat"

echo "[1/3] Installation des binaires et lanceurs dans $LOCAL_BIN..."
mkdir -p "$LOCAL_BIN"
ln -sf "$AICHAT_SRC_DIR/bin/aichat" "$LOCAL_BIN/aichat"
ln -sf "$PROJECT_DIR/scripts/geek-chat" "$LOCAL_BIN/darwinx-chat"
ln -sf "$PROJECT_DIR/scripts/geek-chat" "$LOCAL_BIN/geek-chat"
ln -sf "$PROJECT_DIR/scripts/geek-chat" "$LOCAL_BIN/scribe-chat"
ln -sf "$PROJECT_DIR/scripts/ollama-agent.py" "$LOCAL_BIN/ollama-agent"

echo "[2/3] Liaison de la configuration AIChat dans $USER_AICHAT_CFG..."
mkdir -p "$HOME/.config"
if [ -L "$USER_AICHAT_CFG" ] || [ ! -e "$USER_AICHAT_CFG" ]; then
    ln -sfn "$AICHAT_SRC_DIR" "$USER_AICHAT_CFG"
else
    echo "  -> $USER_AICHAT_CFG existe déjà, sauvegarde vers ${USER_AICHAT_CFG}.bak"
    mv "$USER_AICHAT_CFG" "${USER_AICHAT_CFG}.bak"
    ln -sfn "$AICHAT_SRC_DIR" "$USER_AICHAT_CFG"
fi

echo "[3/3] Vérification de l'installation..."
"$LOCAL_BIN/aichat" --info
echo ""
echo "Installation terminée ! Commandes disponibles :"
echo "  - darwinx-chat         (Mode REPL interactif avec DarwinX - Copilote OS)"
echo "  - geek-chat            (Mode REPL interactif avec Geek - Red Team / Sec)"
echo "  - scribe-chat          (Mode REPL interactif avec Scribe - Logs / Doc)"
echo "  - ollama-agent         (Harnais CLI natif /api/chat ultra-rapide)"
echo "  - aichat -e \"...\"      (Assistant de commandes shell Arch Linux)"
