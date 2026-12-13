# Runbook — Optimisation des Sauvegardes Cloud & Antigravity (Faible Bande Passante)

Ce document capitalise les décisions d'architecture et les bonnes pratiques validées pour les sauvegardes automatiques sur Google Drive via `rclone` et `systemd --user`.

## 1. Principes d'Optimisation Validés
- **Préférer la synchronisation incrémentale (`rclone sync` / `rclone copy`) aux archives `.tar.gz` complètes** : évite de compresser en RAM (`/tmp` sur `tmpfs`) et de ré-uploader des gigaoctets inchangés chaque jour.
- **Un seul compte Google Drive principal** (`charleskamgapr@gmail.com`) pour Antigravity afin d'éviter le double transfert réseau.
- **Limitation de bande passante et concurrence réduite** :
  - `--bwlimit 1M` (1 Mo/s) pour ne pas saturer la connexion.
  - `--transfers 2 --checkers 4 --bind 0.0.0.0` (IPv4 forcé, moins de connexions simultanées).
- **Garde-fou local (0 octet réseau au repos)** : vérifier avec `find ... -newer <stamp>` avant de lancer `rclone` pour Antigravity.
- **Verrou anti-chevauchement (`flock`)** : empêcher deux exécutions simultanées si un transfert précédent est encore en cours.

## 2. Exclusions Indispensables
- **Antigravity (`~/.gemini`)** : exclure `scratch/TestRNApp/**`, `scratch/hackathon_eval/**`, `node_modules/**`, `venv/**`, `.venv/**`, `build/**`, `.gradle/**`, `dist/**`, `__pycache__/**`, `cache/**`, `bin/**`, `plugin_bin/**`, `plugin_data/*/bin/**`, `crashes/**`, `daemon/**`, `.system_generated/tasks/**`, `/config/plugins/**`, `*.db-shm`, `*.lock`.
- **Cloud (`~/Documents/Cloud`)** : exclure `node_modules/**`, `.git/**`, `venv/**`, `.venv/**`, `__pycache__/**`, `*.tmp`, `*.lock`.

## 3. Fréquences des Timers (`systemd --user`)
- **`cloud-sync.timer`** : toutes les **1 heure** (`OnUnitActiveSec=1h`, `RandomizedDelaySec=5min`).
- **`antigravity-backup.timer`** : **1 fois par jour à 20h00** (`OnCalendar=*-*-* 20:00:00`, `RandomizedDelaySec=15min`).

## 4. Points de Vigilance & Diagnostic
- **Timeouts `rclone`** : les appels Google Drive peuvent prendre 10–15 s pour répondre ; utiliser `--contimeout 15s --timeout 60s`.
- **Retrait du `client_id` partagé `rclone`** : Google/rclone retire le `client_id` partagé en 2026 ; configurer un `client_id` OAuth personnel pour éviter toute coupure.
- **Nettoyage Drive** : utiliser `rclone deletefile ... --drive-use-trash=false` pour libérer immédiatement le quota, en veillant à ne pas supprimer la baseline (`antigravity_backup_2026-10-31.tar.gz`) tant que `--max-age` y fait référence.
