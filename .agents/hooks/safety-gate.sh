#!/usr/bin/env bash
# safety-gate.sh — Antigravity PreToolUse hook pour le projet Admin_OS
# Intercepte et valide les appels d'outils run_command, write_to_file, replace_file_content

set -euo pipefail

# Lecture du payload JSON depuis stdin
PAYLOAD=$(cat)

if [ -z "$PAYLOAD" ]; then
    echo '{"decision": "ask", "reason": "Payload vide reçu par safety-gate."}'
    exit 0
fi

TOOL_NAME=$(echo "$PAYLOAD" | jq -r '.toolCall.name // empty')

# 1. Contrôle des commandes shell (run_command)
if [ "$TOOL_NAME" = "run_command" ]; then
    CMD=$(echo "$PAYLOAD" | jq -r '.toolCall.args.CommandLine // empty')

    # --- A. Commandes DESTRUCTRICES -> DENY immédiat ---

    # Tentative d'écriture vers le disque Windows nvme1n1
    if echo "$CMD" | grep -Eq '(>|>>|of=|mkfs|fdisk|parted|dd).*nvme1n1'; then
        jq -n --arg reason "BLOCAGE STRICT : Toute commande d'écriture sur le disque Windows (nvme1n1) est formellement interdite pour protéger le dual-boot." \
            '{decision: "deny", reason: $reason}'
        exit 0
    fi

    # Formatage ou destruction de système de fichiers
    if echo "$CMD" | grep -Eq '(^|[;&|[:space:]])(mkfs|mkfs\.[a-z0-9]+|wipefs|mke2fs)([[:space:]]|$)'; then
        jq -n --arg reason "BLOCAGE STRICT : Formatage direct interdit à l'agent. Les opérations de partitionnement doivent être exécutées manuellement par l'utilisateur lors de l'installation Calamares." \
            '{decision: "deny", reason: $reason}'
        exit 0
    fi

    # Écriture brute via dd vers un disque
    if echo "$CMD" | grep -Eq 'dd([[:space:]].*)?of=/dev/(nvme|sd|vd|hd)'; then
        jq -n --arg reason "BLOCAGE STRICT : Écriture brute de bas niveau via dd interdite pour prévenir toute corruption de disque." \
            '{decision: "deny", reason: $reason}'
        exit 0
    fi

    # Outils de partitionnement en écriture (sauf lecture seule -l, -s, -p)
    if echo "$CMD" | grep -Eq '(^|[;&|[:space:]])(fdisk|gdisk|sgdisk|parted)([[:space:]]|$)' && ! echo "$CMD" | grep -Eq '(-l|--list|-p|-v|--version|-s)'; then
        jq -n --arg reason "BLOCAGE STRICT : Modification de la table de partition interdite. Le partitionnement sera réalisé via Calamares." \
            '{decision: "deny", reason: $reason}'
        exit 0
    fi

    # Suppression globale ou destruction
    if echo "$CMD" | grep -Eq '(^|[;&|[:space:]])(shred|cryptsetup[[:space:]]+(luksFormat|erase))([[:space:]]|$)'; then
        jq -n --arg reason "BLOCAGE STRICT : Commande de destruction ou de chiffrement bas niveau bloquée par le garde-fou." \
            '{decision: "deny", reason: $reason}'
        exit 0
    fi

    if echo "$CMD" | grep -Eq 'rm[[:space:]]+(-[a-zA-Z]*r[a-zA-Z]*f?|-[a-zA-Z]*f[a-zA-Z]*r?)[[:space:]]+(/|/etc|/boot|/usr|/var|/home(/charles)?([[:space:]]|$))'; then
        jq -n --arg reason "BLOCAGE STRICT : Commande rm récursive sur la racine ou l'arborescence utilisateur bloquée." \
            '{decision: "deny", reason: $reason}'
        exit 0
    fi

    # Suppression de paquets système
    if echo "$CMD" | grep -Eq 'pacman[[:space:]]+-R'; then
        jq -n --arg reason "BLOCAGE STRICT : Désinstallation de paquets système (pacman -R) interdite pendant la phase d'inventaire." \
            '{decision: "deny", reason: $reason}'
        exit 0
    fi

    # Altération NVRAM EFI
    if echo "$CMD" | grep -Eq 'efibootmgr[[:space:]]+.*(-B|-c|-o|-b)'; then
        jq -n --arg reason "BLOCAGE STRICT : Modification des entrées NVRAM UEFI bloquée pour préserver le boot Windows." \
            '{decision: "deny", reason: $reason}'
        exit 0
    fi

    # --- B. Commandes SENSIBLES -> FORCE_ASK (Demande confirmation explicite) ---

    # Utilisation de sudo
    if echo "$CMD" | grep -Eq '(^|[;&|[:space:]])sudo([[:space:]]|$)'; then
        jq -n --arg reason "Confirmation explicite requise : la commande requiert les privilèges super-utilisateur (sudo)." \
            '{decision: "force_ask", reason: $reason}'
        exit 0
    fi

    # rclone (actions modifiantes ou suppressions distantes)
    if echo "$CMD" | grep -Eq 'rclone[[:space:]]+(sync|move|delete|purge|copyto)'; then
        jq -n --arg reason "Confirmation explicite requise : opération de transfert ou synchronisation de données cloud (rclone)." \
            '{decision: "force_ask", reason: $reason}'
        exit 0
    fi

    # pacman (installation / mise à jour)
    if echo "$CMD" | grep -Eq 'pacman[[:space:]]+-(S|U|Sy)'; then
        jq -n --arg reason "Confirmation explicite requise : tentative de modification de paquets système (pacman)." \
            '{decision: "force_ask", reason: $reason}'
        exit 0
    fi

    # Altération de services systemd
    if echo "$CMD" | grep -Eq 'systemctl[[:space:]]+(stop|disable|mask|restart|isolate|poweroff|reboot)'; then
        jq -n --arg reason "Confirmation explicite requise : modification de l'état d'un service système (systemctl)." \
            '{decision: "force_ask", reason: $reason}'
        exit 0
    fi

    # Git push (prévention de fuite d'inventaire vers remote public)
    if echo "$CMD" | grep -Eq 'git[[:space:]]+push'; then
        jq -n --arg reason "Confirmation explicite requise : tentative de push Git vers un dépôt distant." \
            '{decision: "force_ask", reason: $reason}'
        exit 0
    fi
fi

# 2. Contrôle de l'écriture de fichiers (write_to_file / replace_file_content)
if [ "$TOOL_NAME" = "write_to_file" ] || [ "$TOOL_NAME" = "replace_file_content" ]; then
    TARGET=$(echo "$PAYLOAD" | jq -r '.toolCall.args.TargetFile // empty')

    WORKSPACE_DIR="/home/charles/Projects/Personal/Admin_OS"
    ARTIFACT_DIR="/home/charles/.gemini/antigravity/brain"

    # Vérifie si le fichier cible est dans le workspace ou le dossier d'artefacts
    case "$TARGET" in
        "$WORKSPACE_DIR"/*|"$WORKSPACE_DIR")
            ;;
        "$ARTIFACT_DIR"/*|"$ARTIFACT_DIR")
            ;;
        *)
            jq -n --arg target "$TARGET" --arg reason "Tentative d'écriture HORS du projet Admin_OS ($TARGET). L'agent est confiné à son workspace." \
                '{decision: "force_ask", reason: $reason}'
            exit 0
            ;;
    esac
fi

# Par défaut, comportement standard (ask)
echo '{"decision": "ask", "reason": "Action standard validée par safety-gate."}'
exit 0
