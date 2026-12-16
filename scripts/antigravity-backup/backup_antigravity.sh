#!/bin/bash
#
# Antigravity Incremental Backup Script (Cycle 10 min)
# - Option 1C : Synchronise tout ~/.gemini/antigravity et ~/.gemini/config (filtré) toutes les 10 min
# - Option 2A : Uniquement le delta depuis la sauvegarde du 31 oct. 2026 (2026-10-31T20:08:54)
#               sans toucher à antigravity_backup_2026-10-31.tar.gz sur Google Drive
# - Option 3B : Uniquement sur le compte principal charleskamgapr@gmail.com
# - Garde-fous : 0 octet réseau au repos (marqueur local), verrou flock, IPv4 forcé, --bwlimit
#

set -euo pipefail

# === CONFIGURATION ===
GEMINI_DIR="$HOME/.gemini"
REMOTE_BASE="charleskamgapr@gmail.com:AntigravityBackup"
REMOTE_CURRENT="${REMOTE_BASE}/current_since_2026-10-31"
REMOTE_HISTORY="${REMOTE_BASE}/history/$(date +%F_%H-%M)"

# Date de référence de l'archive antigravity_backup_2026-10-31.tar.gz conservée sur Drive
BASELINE_CUTOFF="2026-10-31T20:08:54"

EXCLUDE_FILE="${ANTIGRAVITY_EXCLUDE_FILE:-$HOME/.config/antigravity-backup/antigravity-excludes.txt}"
STATE_DIR="$HOME/.cache/antigravity-backup"
STAMP_FILE="${STATE_DIR}/last_sync.stamp"
INITIAL_DONE_FILE="${STATE_DIR}/initial_sync.done"
LOCK_FILE="${XDG_RUNTIME_DIR:-/tmp}/antigravity-backup.lock"
LOG_FILE="${STATE_DIR}/rclone_sync.log"

BWLIMIT="${ANTIGRAVITY_BWLIMIT:-1M}"
RETENTION_DAYS=7
FORCE_SYNC="${1:-}"

mkdir -p "$STATE_DIR"

# === FONCTIONS ===
log() {
    echo "[$(date +'%Y-%m-%d %H:%M:%S')] $*" | tee -a "$LOG_FILE"
}

notify() {
    local urgency="$1"
    local title="$2"
    local body="$3"

    notify-send -u "$urgency" "Antigravity Sync" "$title: $body" 2>/dev/null || true

    local env_file="$HOME/.config/secrets/telegram.env"
    if [[ -f "$env_file" ]]; then
        set -a
        # shellcheck disable=SC1090
        source "$env_file" 2>/dev/null || true
        set +a
        if [[ -n "${TELEGRAM_BOT_TOKEN:-}" ]] && [[ -n "${TELEGRAM_CHAT_ID:-}" ]]; then
            local emoji="ℹ️"
            [[ "$urgency" == "critical" ]] && emoji="🚨"
            local tg_text="${emoji} *Antigravity Sync*
_${title}_
${body}"
            curl -4 -sS --max-time 8 -X POST "https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}/sendMessage" \
                 -H "Content-Type: application/json" \
                 -d "{\"chat_id\": \"${TELEGRAM_CHAT_ID}\", \"text\": \"$tg_text\", \"parse_mode\": \"Markdown\"}" >/dev/null 2>&1 || true
        fi
    fi
}

# === 1. VERROU ANTI-CHEVAUCHEMENT (flock) ===
exec 9>"$LOCK_FILE"
if ! flock -n 9; then
    log "SKIP: Une synchronisation Antigravity est déjà en cours."
    exit 0
fi

# === 2. VÉRIFICATION DU FICHIER D'EXCLUSIONS ===
if [[ ! -f "$EXCLUDE_FILE" ]]; then
    log "ERROR: Fichier d'exclusions introuvable : $EXCLUDE_FILE"
    notify "critical" "Configuration manquante" "Fichier $EXCLUDE_FILE introuvable"
    exit 1
fi

# === 3. GARDE-FOU LOCAL (0 OCTET RÉSEAU SI AUCUN CHANGEMENT DEPUIS 10 MIN) ===
if [[ -f "$INITIAL_DONE_FILE" ]] && [[ -f "$STAMP_FILE" ]] && [[ "$FORCE_SYNC" != "--force" ]]; then
    changed_file=$(find "$GEMINI_DIR/antigravity" "$GEMINI_DIR/config" \
        \( -path "$GEMINI_DIR/antigravity/scratch/TestRNApp" \
        -o -path "$GEMINI_DIR/antigravity/scratch/hackathon_eval" \
        -o -path "$GEMINI_DIR/antigravity/cache" \
        -o -path "$GEMINI_DIR/antigravity/bin" \
        -o -path "$GEMINI_DIR/antigravity/plugin_bin" \
        -o -path "$GEMINI_DIR/antigravity/crashes" \
        -o -path "$GEMINI_DIR/antigravity/daemon" \
        -o -path "$GEMINI_DIR/config/plugins" \
        -o -name "node_modules" \
        -o -name "venv" \
        -o -name ".venv" \
        -o -name ".git" \
        -o -name "tasks" \) -prune \
        -o -type f ! -name "*.db-shm" ! -name "*.lock" -newer "$STAMP_FILE" -print -quit 2>/dev/null || true)

    if [[ -z "$changed_file" ]]; then
        # Aucun fichier modifié au cours des 10 dernières minutes : sortie immédiate (0 octet réseau)
        exit 0
    fi
    log "Changement local détecté (ex: ${changed_file#$GEMINI_DIR/}). Lancement de la synchro..."
else
    log "Première synchronisation (ou --force) du delta depuis le ${BASELINE_CUTOFF}..."
fi

# === 4. VÉRIFICATION CONNECTIVITÉ IPv4 ===
if ! ping -4 -c 1 -W 3 8.8.8.8 &>/dev/null; then
    log "SKIP: Pas de connectivité IPv4. Report au prochain cycle de 10 min."
    exit 0
fi

# Marqueur temporel capturé juste avant le lancement de rclone
NEXT_STAMP="${STATE_DIR}/next_sync.stamp"
touch "$NEXT_STAMP"

# Rotation du log s'il dépasse 2 Mio
if [[ -f "$LOG_FILE" ]] && [[ $(stat -c%s "$LOG_FILE" 2>/dev/null || echo 0) -gt 2097152 ]]; then
    mv -f "$LOG_FILE" "${LOG_FILE}.old"
fi

# === 5. SYNCHRONISATION DIFFÉRENTIELLE RCLONE (IPv4, SANS ARCHIVE EN RAM) ===
if ! rclone copy "$GEMINI_DIR" "$REMOTE_CURRENT" \
    --bind 0.0.0.0 \
    --bwlimit "$BWLIMIT" \
    --tpslimit 2 \
    --tpslimit-burst 2 \
    --max-age "$BASELINE_CUTOFF" \
    --filter-from "$EXCLUDE_FILE" \
    --backup-dir "$REMOTE_HISTORY" \
    --local-no-check-updated \
    --fast-list \
    --transfers 2 \
    --checkers 2 \
    --contimeout 15s \
    --timeout 60s \
    --retries 5 \
    --retries-sleep 30s \
    --low-level-retries 10 \
    --stats 10s \
    --stats-one-line \
    --log-file="$LOG_FILE" \
    --log-level=INFO; then
    rm -f "$NEXT_STAMP"
    log "ERROR: Échec de rclone copy vers $REMOTE_CURRENT"
    notify "critical" "Échec de synchronisation" "Consultez $LOG_FILE"
    exit 1
fi

# Validation du marqueur de réussite
mv -f "$NEXT_STAMP" "$STAMP_FILE"

if [[ ! -f "$INITIAL_DONE_FILE" ]]; then
    touch "$INITIAL_DONE_FILE"
    notify "low" "Initialisation terminée" "Delta depuis le 31 oct. synchronisé vers $REMOTE_CURRENT"
fi

# === 6. RÉTENTION DE L'HISTORIQUE (1 FOIS PAR JOUR MAXIMUM) ===
RETENTION_STAMP="${STATE_DIR}/last_retention.stamp"
if [[ ! -f "$RETENTION_STAMP" ]] || [[ -n $(find "$RETENTION_STAMP" -mtime +0 2>/dev/null || true) ]]; then
    log "Nettoyage des versions d'historique de plus de ${RETENTION_DAYS} jours..."
    rclone delete "${REMOTE_BASE}/history" \
        --bind 0.0.0.0 \
        --min-age "${RETENTION_DAYS}d" \
        --contimeout 15s \
        --timeout 60s \
        --retries 1 \
        --log-file="$LOG_FILE" \
        --log-level=ERROR 2>/dev/null || true
    rclone rmdirs "${REMOTE_BASE}/history" --bind 0.0.0.0 --leave-root 2>/dev/null || true
    touch "$RETENTION_STAMP"
fi

log "Synchronisation terminée avec succès."
exit 0
