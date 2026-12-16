#!/bin/bash
set -euo pipefail

SOURCE_DIR="$HOME/Documents/Cloud"
REMOTE="charleskamgapr@gmail.com:Cloud"
EXCLUDE_FILE="${CLOUD_EXCLUDE_FILE:-$HOME/.config/cloud-sync/cloud-excludes.txt}"
STATE_DIR="$HOME/.cache/cloud-sync"
LOG_FILE="${STATE_DIR}/sync_cloud.log"
LOCK_FILE="${XDG_RUNTIME_DIR:-/tmp}/cloud-sync.lock"
BWLIMIT="${CLOUD_BWLIMIT:-1M}"

mkdir -p "$SOURCE_DIR" "$STATE_DIR"

exec 9>"$LOCK_FILE"
if ! flock -n 9; then
    echo "[$(date +'%Y-%m-%d %H:%M:%S')] SKIP: Synchronisation Cloud déjà en cours." >> "$LOG_FILE"
    exit 0
fi

notify_error() {
    local title="$1"
    local body="$2"

    notify-send -u "critical" "Cloud Sync Error" "$title: $body" 2>/dev/null || true

    local env_file="$HOME/.config/secrets/telegram.env"
    if [[ -f "$env_file" ]]; then
        set -a
        # shellcheck disable=SC1090
        source "$env_file" 2>/dev/null || true
        set +a
        if [[ -n "${TELEGRAM_BOT_TOKEN:-}" ]] && [[ -n "${TELEGRAM_CHAT_ID:-}" ]]; then
            local tg_text="🚨 *Cloud Sync Error*
_${title}_
${body}"
            curl -4 -sS --max-time 8 -X POST "https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}/sendMessage" \
                 -H "Content-Type: application/json" \
                 -d "{\"chat_id\": \"${TELEGRAM_CHAT_ID}\", \"text\": \"$tg_text\", \"parse_mode\": \"Markdown\"}" >/dev/null 2>&1 || true
        fi
    fi
}

if ! ping -4 -c 1 -W 3 8.8.8.8 &>/dev/null; then
    echo "[$(date +'%Y-%m-%d %H:%M:%S')] SKIP: Pas de connectivité IPv4." >> "$LOG_FILE"
    exit 0
fi

if [[ -f "$LOG_FILE" ]] && [[ $(stat -c%s "$LOG_FILE" 2>/dev/null || echo 0) -gt 2097152 ]]; then
    mv -f "$LOG_FILE" "${LOG_FILE}.old"
fi

RCLONE_ARGS=(
    --bind 0.0.0.0
    --bwlimit "$BWLIMIT"
    --tpslimit 2
    --tpslimit-burst 2
    --fast-list
    --transfers 2
    --checkers 2
    --contimeout 15s
    --timeout 60s
    --retries 5
    --retries-sleep 30s
    --low-level-retries 10
    --log-file="$LOG_FILE"
    --log-level=INFO
    --stats=10s
    --stats-one-line
    --stats-log-level=INFO
)

if [[ -f "$EXCLUDE_FILE" ]]; then
    RCLONE_ARGS+=(--exclude-from "$EXCLUDE_FILE")
fi

notify-send -u "low" "Cloud Sync" "Synchronisation vers Google Drive en cours (limite ${BWLIMIT}/s)..." 2>/dev/null || true

if ! rclone sync "$SOURCE_DIR" "$REMOTE" "${RCLONE_ARGS[@]}"; then
    notify_error "rclone sync failed" "Consultez $LOG_FILE pour plus de détails."
    exit 1
fi

TRANSFERRED_SIZE="0 B"
transferred_line=$(grep -E "INFO  :.*[0-9]+\.?[0-9]*[KMGT]?i?B\s+/.*[0-9]+\.?[0-9]*[KMGT]?i?B" "$LOG_FILE" | tail -1) || true
if [[ -n "$transferred_line" ]]; then
    TRANSFERRED_SIZE=$(echo "$transferred_line" | grep -oE '[0-9]+\.?[0-9]*[KMGT]?i?B' | head -1)
fi

notify-send -u "low" "Cloud Sync" "Synchronisation terminée ($TRANSFERRED_SIZE transférés)." 2>/dev/null || true
