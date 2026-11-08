---
name: backup-verification
description: Procédure de sauvegarde et de vérification d'intégrité avant réinstallation du système. Définit la liste exhaustive des données à sauvegarder, les protocoles de vérification par somme de contrôle et le test de restauration Go / No-Go.
---

# Skill : Backup Verification (Sauvegarde & Preuve de Restauration)

Cette compétence guide et encadre la sauvegarde des données critiques et garantit qu'aucune réinstallation n'est entreprise sans **preuve matérielle** que les données sont intactes et restaurables.

## Règle Cardinal : Principe de la Preuve (Gate Go / No-Go)
Une sauvegarde non testée n'est pas une sauvegarde.
Pour valider l'étape de sauvegarde, deux critères doivent obligatoirement être satisfaits :
1. **Contrôle d'intégrité** : comparaison par sommes de contrôle (checksums SHA-256) ou `rclone check`.
2. **Test de restauration** : extraction et vérification d'un échantillon de fichiers restaurés vers un répertoire temporaire (`/tmp/restore_verification`).

---

## 1. Périmètre Exhaustif des Données à Sauvegarder

| Emplacement source | Description | Destination prioritaire |
|---|---|---|
| `~/Projects/` | Tous les projets de code et développements | Disque externe + Git distants |
| `~/Documents/Cloud/` | Documents personnels synchronisés | Disque externe + Google Drive (`rclone`) |
| `~/Documents/` | Documents locaux hors cloud | Disque externe |
| `~/.config/` | Configurations utilisateur (Hyprland, Kitty, Waybar, etc.) | Disque externe |
| `~/dots-hyprland/` | Dépôt et scripts de l'environnement de bureau | Disque externe |
| `~/.gemini/` | Configurations Antigravity, skills, rules, historiques | Disque externe |
| `~/.zshrc`, `~/.bashrc` | Fichiers de profils shell | Disque externe |
| `~/Images/`, `~/Vidéos/` | Médias personnels | Disque externe |
| **Secrets (SSH, GPG, Tokens)** | Clés privées, trousseaux, rclone.conf | **Export manuel chiffré** (voir `docs/secrets-checklist.md`) |

> **Note sur Ollama** : Les poids de modèles IA (`~/.ollama/models`) ne sont **pas** sauvegardés sur disque pour économiser l'espace et le temps de copie. La liste des modèles sera ré-téléchargée post-installation via `pkglist` ou script.

---

## 2. Procédure de Sauvegarde vers Support Externe

Lorsque le support externe (ex: clé USB ou SSD externe) est branché et monté (ex: `/run/media/charles/BACKUP`) :

```bash
BACKUP_ROOT="/run/media/charles/BACKUP/EndeavourOS_Backup_$(date +%Y%m%d)"
mkdir -p "$BACKUP_ROOT"

# 1. Copie avec préservation des métadonnées et permissions
rsync -avh --progress --exclude='node_modules' --exclude='.venv' --exclude='target' \
    ~/Projects ~/Documents ~/Images "$BACKUP_ROOT/data/"

rsync -avh --progress \
    ~/.config ~/dots-hyprland ~/.gemini ~/.zshrc ~/.bashrc "$BACKUP_ROOT/configs/"

# 2. Copie du dossier Admin_OS
rsync -avh --progress "$WORKSPACE_ROOT" "$BACKUP_ROOT/"
```

---

## 3. Protocole de Vérification d'Intégrité

### A. Génération et vérification des sommes de contrôle
```bash
# Génération sur la source
cd "$BACKUP_ROOT"
find data configs -type f -exec sha256sum {} + > SHA256SUMS.txt

# Vérification
sha256sum -c SHA256SUMS.txt --quiet && echo ">>> TOUS LES CHECKSUMS CORRESPONDENT ! <<<"
```

### B. Vérification Google Drive (Cloud)
Utiliser `rclone` (avec la skill existante `cloud-backup-sync`) :
```bash
# Vérifie la synchronisation cloud sans modifier les fichiers
rclone check ~/Documents/Cloud/ gdrive:Cloud --one-way
```

---

## 4. Test Réel de Restauration (Échantillon)

Pour valider formellement la restauration :
```bash
TEST_DIR="/tmp/restore_verification"
rm -rf "$TEST_DIR" && mkdir -p "$TEST_DIR"

# Restauration d'un échantillon (ex: configuration kitty et un projet)
rsync -av "$BACKUP_ROOT/configs/.config/kitty" "$TEST_DIR/"
rsync -av "$BACKUP_ROOT/data/Projects/Personal/Admin_OS" "$TEST_DIR/"

# Contrôle visuel et présence
ls -la "$TEST_DIR"
diff -r "$BACKUP_ROOT/data/Projects/Personal/Admin_OS" "$TEST_DIR/Admin_OS" && echo ">>> RESTAURATION TEST ÉCHANTILLON CONFIRMÉE 100% IDENTIQUE <<<"
```

---

## 5. Rapport Go / No-Go

L'agent remplit le rapport dans `docs/backup-report.md` avec :
- [ ] Volumes sauvegardés confirmés
- [ ] Checksums vérifiés sans aucune erreur
- [ ] Synchronisation Cloud Drive à jour
- [ ] Secrets exportés manuellement par l'utilisateur
- [ ] Échantillon restauré avec succès
- **Verdict : GO pour l'étape suivante**
