# Admin_OS — Base de Connaissances & Administration Système

**Admin_OS** est le dépôt central d'administration, d'automatisation des sauvegardes et de préparation système pour **EndeavourOS / Arch Linux** avec **Hyprland**. Il regroupe les runbooks, l'inventaire matériel/logiciel, les scripts de sauvegarde incrémentale à faible bande passante, le déploiement/rollback Hyprland (`43PR`), les wrappers d'agents IA locaux (`Ollama` / `aichat`) ainsi que les règles de sécurité encadrant les agents IA ([AGENTS.md](AGENTS.md)).

---

## Table des Matières

1. [Architecture Globale](#1-architecture-globale)
2. [Cartographie du Dépôt](#2-cartographie-du-dépôt)
3. [Sauvegardes Automatisées (Google Drive / `rclone`)](#3-sauvegardes-automatisées-google-drive--rclone)
4. [Gestion Hyprland & Thèmes (`43PR`)](#4-gestion-hyprland--thèmes-43pr)
5. [Agents IA Locaux (`Ollama` & `aichat`)](#5-agents-ia-locaux-ollama--aichat)
6. [Réinstallation Système, Inventaire & Skills](#6-réinstallation-système-inventaire--skills)
7. [Sécurité & Gouvernance Agent](#7-sécurité--gouvernance-agent)
8. [Aide-Mémoire Rapide (Cheat Sheet)](#8-aide-mémoire-rapide-cheat-sheet)

---

## 1. Architecture Globale

```mermaid
flowchart TD
    Repo["Admin_OS (master @ origin)"] --> Backups["Sauvegardes Automatisées (systemd --user + rclone)"]
    Repo --> Hypr["Environnement Hyprland / 43PR"]
    Repo --> AI["Agents IA Locaux (Ollama / aichat)"]
    Repo --> Reinstall["Réinstallation & Inventaire (EndeavourOS Btrfs)"]

    Backups --> T1["antigravity-backup.timer (20h00 / jour)"]
    T1 --> S1["backup_antigravity.sh (flock + find -newer + --bwlimit 1M)"]
    S1 --> D1["Google Drive: charleskamgapr@gmail.com:AntigravityBackup"]

    Backups --> T2["cloud-sync.timer (toutes les 1h)"]
    T2 --> S2["sync_cloud.sh (flock + --bwlimit 1M)"]
    S2 --> D2["Google Drive: charleskamgapr@gmail.com:Cloud"]
```

### Historique & Organisation Git
- **Dépôt distant** : `git@github.com:charles-kamga/admin_os.git`
- **`master`** : branche principale intégrant l'ensemble du projet (documentation, runbooks, sauvegardes, Hyprland/43PR, agents IA).
- **`feat/hyprland`** *(mergée via PR #1)* : scripts de déploiement/rollback Hyprland & configurations `saved_43pr`.
- **`feat/ollama-aichat`** *(mergée via PR #2)* : agent Python Ollama, wrappers `*-chat`, `Modelfiles` et configurations `aichat`.
- **Éléments exclus via `.gitignore`** : archives locales (`*.tar.gz`, `backups/`), binaire compilé `test-configs/aichat/bin/`, dépôts Git imbriqués (`43PR-dotfiles/`), et tout secret/clé privée (`*.key`, `rclone.conf`, `.env`).

---

## 2. Cartographie du Dépôt

| Chemin | Rôle |
| :--- | :--- |
| [AGENTS.md](AGENTS.md) | Règles permanentes de sécurité, sanctuarisation disque (`nvme1n1`), politique zéro secret et exceptions autorisées. |
| [docs/](docs/) | Base documentaire : décisions d'architecture, runbook sauvegardes, personnalisations Hyprland, guide post-install, checklist secrets. |
| [scripts/antigravity-backup/](scripts/antigravity-backup/) | Sauvegarde incrémentale quotidienne d'Antigravity (`~/.gemini`) vers Google Drive. |
| [scripts/cloud-sync/](scripts/cloud-sync/) | Synchronisation incrémentale horaire de `~/Documents/Cloud` vers Google Drive. |
| [scripts/](scripts/) | Utilitaires Hyprland (`deploy_43pr.sh`, `rollback_hyprland.sh`, etc.), agents IA (`ollama-agent.py`, `geek-chat`), restauration (`restore_antigravity.sh`), `qr-generator`. |
| [test-configs/](test-configs/) | Configurations sauvegardées `saved_43pr/` (Hyprland, Quickshell, Rofi, Kitty, Matugen, thèmes) et `aichat/` (`config.yaml`, `Modelfile.*`, `functions/`). |
| [inventory/](inventory/) | Instantanés système en lecture seule (`inventory/latest` -> `20261108_091431`). |
| [.agents/skills/](.agents/skills/) | Skills spécialisées : `system-inventory`, `backup-verification`, `reinstall-planning`. |

---

## 3. Sauvegardes Automatisées (Google Drive / `rclone`)

Conçues pour préserver une connexion à **faible bande passante**, les deux sauvegardes reposent sur `rclone` en mode incrémental avec limitation de débit (`--bwlimit 1M`), concurrence réduite (`--transfers 2`), IPv4 forcé (`--bind 0.0.0.0`) et verrou anti-chevauchement (`flock`).

### A. Sauvegarde Antigravity (`scripts/antigravity-backup/`)
- **Script** : [scripts/antigravity-backup/backup_antigravity.sh](scripts/antigravity-backup/backup_antigravity.sh)
- **Source** : `~/.gemini/antigravity` et `~/.gemini/config`
- **Destination** : `charleskamgapr@gmail.com:AntigravityBackup/current_since_2026-10-31` (avec historique des versions modifiées dans `history/` conservé 7 jours).
- **Fréquence** : **1 fois par jour à 20h00** ([antigravity-backup.timer](scripts/antigravity-backup/antigravity-backup.timer), `Persistent=true`).
- **Garde-fou 0 octet** : vérifie via `find ... -newer ~/.cache/antigravity-backup/last_sync.stamp` qu'un fichier pertinent a été modifié avant d'ouvrir la moindre connexion réseau.
- **Exclusions** ([antigravity-excludes.txt](scripts/antigravity-backup/antigravity-excludes.txt)) : `scratch/TestRNApp/**`, `scratch/hackathon_eval/**`, `node_modules/**`, `venv/**`, `.venv/**`, `build/**`, `.gradle/**`, `dist/**`, `__pycache__/**`, `cache/**`, `bin/**`, `plugin_bin/**`, `plugin_data/*/bin/**`, `crashes/**`, `daemon/**`, `.system_generated/tasks/**`, `/config/plugins/**`, `*.db-shm`, `*.lock`.
- **Restauration** : [scripts/restore_antigravity.sh](scripts/restore_antigravity.sh)

### B. Synchronisation Cloud (`scripts/cloud-sync/`)
- **Script** : [scripts/cloud-sync/sync_cloud.sh](scripts/cloud-sync/sync_cloud.sh)
- **Source** : `~/Documents/Cloud`
- **Destination** : `charleskamgapr@gmail.com:Cloud`
- **Fréquence** : **Toutes les 1 heure** ([cloud-sync.timer](scripts/cloud-sync/cloud-sync.timer), `Persistent=true`).
- **Exclusions** ([cloud-excludes.txt](scripts/cloud-sync/cloud-excludes.txt)) : `node_modules/**`, `.git/**`, `venv/**`, `.venv/**`, `__pycache__/**`, `*.tmp`, `*.lock`.

### C. Installation & Supervision
```bash
# Déployer (ou mettre à jour) les scripts et réactiver les timers systemd --user
./scripts/antigravity-backup/install.sh
./scripts/cloud-sync/install.sh

# Vérifier l'état des timers
systemctl --user list-timers --all --no-pager

# Suivre les logs en direct
tail -f ~/.cache/antigravity-backup/rclone_sync.log
tail -f ~/.cache/cloud-sync/sync_cloud.log
```

> **Note `rclone`** : Les remotes utilisent actuellement le `client_id` Google Drive partagé par défaut de `rclone` (en cours de retrait en 2026). Penser à configurer un `client_id` OAuth personnel pour éviter toute coupure future. Voir aussi [docs/backup-optimization-runbook.md](docs/backup-optimization-runbook.md).

---

## 4. Gestion Hyprland & Thèmes (`43PR`)

Le dépôt inclut les outils de sauvegarde, bascule et restauration de l'environnement graphique Hyprland (`dots-hyprland` / `43PR`) :

- [scripts/backup_current_hyprland.sh](scripts/backup_current_hyprland.sh) : sauvegarde l'état actuel de la configuration Hyprland avant modification.
- [scripts/deploy_43pr.sh](scripts/deploy_43pr.sh) : déploie la configuration `43PR`.
- [scripts/switch_to_43pr.sh](scripts/switch_to_43pr.sh) : bascule vers l'environnement `43PR`.
- [scripts/rollback_hyprland.sh](scripts/rollback_hyprland.sh) : restaure la configuration précédente en cas de régression.
- [test-configs/saved_43pr/](test-configs/saved_43pr/) : instantané complet des configurations (`hypr/`, `quickshell/`, `rofi/`, `kitty/`, `matugen/`, thèmes `.toml` et templates).
- Documentation détaillée : [docs/hyprland-customizations.md](docs/hyprland-customizations.md).

---

## 5. Agents IA Locaux (`Ollama` & `aichat`)

- [scripts/ollama-agent.py](scripts/ollama-agent.py) : script Python d'orchestration d'agents Ollama locaux.
- [scripts/geek-chat](scripts/geek-chat) *(et liens symboliques `darwinx-chat`, `scribe-chat`)* : lanceurs CLI pour les profils conversationnels spécialisés.
- [scripts/install-aichat.sh](scripts/install-aichat.sh) : installation et configuration de `aichat`.
- [test-configs/aichat/](test-configs/aichat/) :
  - `config.yaml` : configuration principale `aichat`.
  - `Modelfile.darwinx`, `Modelfile.geek`, `Modelfile.scribe` : définitions des modèles locaux Ollama.
  - `functions/` (`functions.json`, `bin/execute_command`, `bin/web_fetch`, `bin/web_search`) : outils exposés aux agents.

---

## 6. Réinstallation Système, Inventaire & Skills

L'objectif initial d'`Admin_OS` est de sécuriser la réinstallation propre d'**EndeavourOS** en dual-boot Windows :

- **Architecture disque validée** ([docs/decisions.md](docs/decisions.md)) :
  - Disque Windows (`nvme1n1` — 238,5 Go) : **strictement intouchable**.
  - Disque Linux (`nvme0n1` — 476,9 Go) : **Btrfs** avec sous-volumes (`@`, `@home`, `@cache`, `@log`) et **GRUB + `grub-btrfs`** pour booter sur snapshots.
- **Documentation opérationnelle** :
  - [docs/post-install-guide.md](docs/post-install-guide.md) : procédure post-installation au premier boot.
  - [docs/secrets-checklist.md](docs/secrets-checklist.md) : liste de vérification manuelle des secrets à exporter avant formatage (clés SSH, GPG, `rclone.conf`, réseaux Wi-Fi, trousseaux).
- **Inventaire système** : [inventory/latest/](inventory/latest/) contient les instantanés en lecture seule (paquets, services, matériel).
- **Skills Antigravity du projet** (`.agents/skills/`) :
  - `system-inventory` : collecte en lecture seule de l'état système.
  - `backup-verification` : protocole de sauvegarde, sommes de contrôle SHA-256 et test de restauration Go / No-Go.
  - `reinstall-planning` : blueprint Calamares et scripts de restauration post-installation.

---

## 7. Sécurité & Gouvernance Agent

Tout agent travaillant dans ce dépôt doit respecter [AGENTS.md](AGENTS.md) :
1. **Mode Observation par défaut** : pas d'écriture hors `Admin_OS/`, sauf exceptions explicitement autorisées (`git` dans `Admin_OS/`, installation des scripts de sauvegarde dans `~/.local/bin/`, `~/.config/{antigravity-backup,cloud-sync,systemd/user}/` et `systemctl --user`).
2. **Sanctuarisation physique** : interdiction absolue de toucher à `nvme1n1` et d'exécuter des commandes destructrices (`mkfs.*`, `wipefs`, `dd`, `fdisk`/`parted`, `rm -rf /`, `pacman -R*`).
3. **Politique Zéro Fuite de Secrets** : ne jamais lire, copier ou afficher le contenu des clés privées, `rclone.conf`, fichiers `.env` ou trousseaux.

---

## 8. Aide-Mémoire Rapide (Cheat Sheet)

```bash
# Lancer manuellement une sauvegarde immédiate
systemctl --user start antigravity-backup.service
systemctl --user start cloud-sync.service

# Vérifier les derniers journaux systemd des sauvegardes
journalctl --user -u antigravity-backup.service -u cloud-sync.service -n 30 --no-pager

# Tester une synchro Cloud sans rien transférer (dry-run)
rclone sync ~/Documents/Cloud "charleskamgapr@gmail.com:Cloud" \
  --exclude-from ~/.config/cloud-sync/cloud-excludes.txt --dry-run

# Vérifier le statut Git du dépôt
git status -sb && git branch -a
```
