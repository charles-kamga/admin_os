# Admin_OS — Règles de Sécurité & Contexte Agent

Ce document définit les règles permanentes, les contraintes de sécurité et le protocole opératoire pour tout agent travaillant sur le projet **Admin_OS**.

---

## 1. Contexte du Projet & Objectif

L'objectif de ce projet est de préparer une réinstallation propre du système d'exploitation vers **EndeavourOS** avec **Hyprland**, en préservant le dual-boot Windows et en garantissant zéro perte de données.

### Décisions d'Architecture Validées
- **Distribution cible** : EndeavourOS (installateur Calamares) avec l'environnement Hyprland actuel (`dots-hyprland`).
- **Disque Windows (`nvme1n1` - 238.5 Go)** : **STRICTEMENT INTÉGRIBLE & INTOUCHABLE**. Le dual-boot doit être préservé.
- **Disque Linux (`nvme0n1` - 476.9 Go)** :
  - La partition `nvme0n1p2` (176.9 Go NTFS, libellée « Games ») sera supprimée (aucun fichier critique).
  - L'intégralité du disque `nvme0n1` sera dédiée à Linux en **Btrfs** avec sous-volumes (`@`, `@home`, `@cache`, `@log`).
  - Chargeur de démarrage : **GRUB avec `grub-btrfs`** (permettant le boot direct sur snapshots Btrfs en cas de problème de mise à jour) et une partition EFI (ESP) d'environ 1 Go.
- **Stratégie de sauvegarde** :
  - Support externe physique (disque dur / SSD USB) pour l'intégralité des données et de l'arborescence de configuration.
  - Synchronisation Google Drive (via `rclone` / `cloud-backup-sync`) pour les documents vitaux.
- **Persistance du projet `Admin_OS`** :
  - Dépôt Git local synchronisé sur le disque externe de sauvegarde et copié sur Google Drive pour être directement accessible et exécutable après le premier boot du nouvel OS.

---

## 2. Règles de Sécurité Absolues (Non-Négociables)

1. **Mode Observation (Read-Only) par défaut**
   - L'agent n'exécute que des commandes de lecture/diagnostic sur le système hôte.
   - Toute création ou modification de fichier est **strictement cantonnée au répertoire `Admin_OS/`**.
   - Ne jamais modifier de fichier dans `/etc`, `/boot`, `/usr`, `/var`, `/home/charles` (hors `Admin_OS`).
    - **Exceptions autorisées sur demande explicite de l'utilisateur** :
     - Opérations Git dans `Admin_OS/` (`git add`, `git commit`, `git push`, `gh repo create`).
     - Installation de scripts utilisateur dans `~/.local/bin/`, `~/.config/antigravity-backup/`, `~/.config/cloud-sync/`, `~/.config/systemd/user/` et gestion des unités via `systemctl --user`.

2. **Sanctuarisation des Disques Physiques & Partitions**
   - **Interdiction absolue d'écrire sur `nvme1n1` et ses partitions**.
   - Ne jamais exécuter de commande risquant d'altérer la table de partitionnement de `nvme1n1`.
   - Toujours identifier les disques et partitions par **UUID ou PARTUUID**, jamais par les désignations dynamiques `/dev/nvmeXnY` qui peuvent permuter lors du boot.

3. **Commandes Strictement Interdites à l'Agent (Même avec `sudo`)**
   L'agent ne doit **JAMAIS** proposer d'exécuter lui-même :
   - Formatage : `mkfs.*`, `wipefs`, `mke2fs`
   - Écriture brute : `dd of=/dev/…`
   - Outils de partitionnement en écriture : `fdisk`, `gdisk`, `sgdisk`, `parted`
   - Chiffrement destructeur : `cryptsetup luksFormat`, `shred`
   - Altération du firmware EFI / NVRAM : `efibootmgr -B`, `efibootmgr -c`
   - Altération de chargeur : `grub-install` hors chroot de restauration explicitement documenté
   - Suppression en masse : `rm -rf /` ou `rm -r` en dehors du dossier de travail
   - Suppression de paquets système : `pacman -R*`
   > **Règle d'or** : Les commandes destructrices ou d'installation physique sont **conçues et documentées** par l'agent, mais **exécutées manuellement par l'utilisateur** dans son terminal ou via l'installateur Calamares.

4. **Politique Zéro Fuite de Secrets**
   - **Ne jamais afficher, lire le contenu, copier ou inclure dans l'inventaire** :
     - Les clés privées (`~/.ssh/id_*`, `~/.gnupg/private-keys-v1.d`)
     - Les configurations cloud (`~/.config/rclone/rclone.conf`)
     - Les mots de passe et trousseaux (`keyring`, `kwallet`, `/etc/NetworkManager/system-connections/`)
     - Les jetons d'accès et variables d'environnement (`.env`, auth tokens Antigravity)
   - L'inventaire relève **uniquement l'existence et l'emplacement** des secrets pour générer une checklist d'exportation manuelle protégée.

5. **Contrôle et Justification de `sudo`**
   - Toute commande nécessitant les privilèges root doit être **justifiée avant son exécution**.
   - Le hook de sécurité technique intercepte et force la validation interactive de l'utilisateur (`force_ask`).

6. **Principe de Preuve de Sauvegarde (Gate Go / No-Go)**
   - Une sauvegarde n'est considérée comme valide qu'après :
     1. Calcul et vérification de sommes de contrôle (checksums SHA-256) ou `rclone check`.
     2. Test réel de restauration d'un échantillon représentatif vers un dossier temporaire.
   - On ne passe jamais à l'étape suivante tant que ce contrôle n'a pas réussi.

---

## 3. Workflow Phasé du Projet

Le projet suit 7 phases séquentielles strictes avec des points d'arrêt (« Gates ») exigeant l'accord explicite de l'utilisateur :

```mermaid
graph TD
    P1[Phase 1: Configuration Agent & Sécurité] --> G1{Gate 1 Validé}
    G1 --> P2[Phase 2: Inventaire Système Read-Only]
    P2 --> G2{Gate 2 Validé}
    G2 --> P3[Phase 3: Sauvegarde & Preuve de Restauration]
    P3 --> G3{Gate 3 Validé - Go/No-Go}
    G3 --> P4[Phase 4: Blueprint d'Installation & Scripts Post-Install]
    P4 --> G4{Gate 4 Validé}
    G4 --> P5[Phase 5: Exportation & Synchronisation d'Admin_OS]
    P5 --> G5{Gate 5 Validé}
    G5 --> P6[Phase 6: Réinstallation EndeavourOS via Calamares par l'Utilisateur]
    P6 --> P7[Phase 7: Premier Boot & Restauration Post-Install]
```

### Rôles des Skills Spécialisées
- **`system-inventory`** : Réalise la collecte automatisée et en lecture seule de l'état système dans `inventory/<horodatage>/` (paquets natifs, AUR, Flatpaks, services systemd, matériel, GPU, configurations modifiées dans `/etc`, modèles Ollama par nom).
- **`backup-verification`** : Établit la checklist exhaustive des dossiers à sauvegarder, orchestre la copie vers le disque externe et Drive, et valide la preuve de restauration.
- **`reinstall-planning`** : Fournit le guide précis des paramètres Calamares (Btrfs, sous-volumes, GRUB) et génère les scripts de restauration automatisée (`restore-packages.sh`, réactivation des services, remise en place des configurations).
