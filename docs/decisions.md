# Registre des Décisions d'Architecture — Admin_OS

Ce document formalise les décisions prises lors de la phase de cadrage et de l'interview technique `/grill-me` du 8 novembre 2026.

---

## 1. Distribution & Environnement
- **Choix** : EndeavourOS (base Arch Linux) avec l'environnement de bureau actuel Hyprland (`dots-hyprland`).
- **Motif** : Profiter de l'installateur graphique Calamares, des outils de maintenance EndeavourOS (`eos-rankmirrors`, `eos-update`), tout en restant 100% compatible avec les dépôts officiels Arch Linux et l'AUR, sans réapprendre une autre stack graphique.

## 2. Sanctuarisation des Disques & Dual-Boot
- **Disque Windows (`nvme1n1`)** :
  - Capacité : 238.5 Go.
  - Partitions : ESP 200 Mo, MSR 16 Mo, Windows OS 237.4 Go NTFS, Recovery 904 Mo NTFS.
  - Décision : **Strictement sanctuarisé**. Aucune écriture, aucun formatage, préservation totale du dual-boot Windows 11/10.
- **Disque Linux (`nvme0n1`)** :
  - Capacité : 476.9 Go.
  - Suppression validée de la partition NTFS « Games » (`nvme0n1p2` - 176.9 Go).
  - Allocation de l'intégralité du disque physique à EndeavourOS.

## 3. Système de Fichiers & Partitionnement
- **Système de fichiers** : **Btrfs** avec sous-volumes standards.
  - `@` monté sur `/`
  - `@home` monté sur `/home`
  - `@cache` monté sur `/var/cache`
  - `@log` monté sur `/var/log`
- **Avantages** : Isolation des données personnelles lors de futures réinstallations, snapshots instantanés avant et après chaque mise à jour pacman, compression transparente `zstd`.
- **Partition EFI (ESP)** : Création d'une partition FAT32 de **1000 Mo (1 Go)** à `/boot/efi` avec drapeaux `boot, esp` (remplace l'ancienne partition de 100 Mo qui était trop étriquée).

## 4. Chargeur de Démarrage (Bootloader)
- **Choix** : **GRUB avec intégration `grub-btrfs`**.
- **Motif** : Permet de booter directement sur un snapshot Btrfs depuis l'écran GRUB en cas de mise à jour défaillante sans nécessiter de live USB.

## 5. Politique de Sécurité & Garde-Fous Agents
- **Niveau de verrouillage** : Verrouillage strict.
- **Hook PreToolUse** :
  - `deny` immédiat sur toutes les commandes destructrices (`mkfs`, `wipefs`, `dd of=/dev/…`, modifications partitionnement, écriture sur `nvme1n1`, suppression récursive sur `/` ou `/home`).
  - `force_ask` sur toute commande avec élévation de privilèges (`sudo`), synchronisation cloud (`rclone`), modification de paquets (`pacman`), ou écriture de fichiers hors du répertoire `Admin_OS`.

## 6. Politique de Secrets & Données Volumineuses
- **Zéro fuite** : L'inventaire note l'existence des secrets sans jamais lire leur contenu en clair.
- **Export manuel** : L'utilisateur utilise le guide `docs/secrets-checklist.md` pour archiver et chiffrer ses clés lui-même.
- **Ollama** : Les modèles sont listés par nom (`ollama list`) pour être ré-téléchargés automatiquement après installation, sans copier les dizaines de gigaoctets de poids sur le disque de backup.

## 7. Sauvegarde & Restauration
- **Supports** : Support physique externe (disque dur / SSD USB) + miroir Google Drive via `rclone`.
- **Condition Go / No-Go** : Preuve de restauration par vérification de checksums SHA-256 et test réel d'extraction d'un échantillon avant toute modification de partition.
