---
name: reinstall-planning
description: Planification de la réinstallation propre d'EndeavourOS et génération des scripts de restauration post-installation. Définit le blueprint Calamares (Btrfs, sous-volumes, GRUB), la procédure de réinstallation des paquets et la remise en service de l'environnement Hyprland.
---

# Skill : Reinstall Planning (Blueprint d'Installation & Restauration)

Cette compétence assiste l'utilisateur dans la configuration de l'installateur Calamares EndeavourOS et génère les scripts automatisés de remise en service post-premier boot.

---

## 1. Blueprint d'Installation Calamares (EndeavourOS)

Lors du démarrage sur la clé USB Live EndeavourOS et du lancement de l'installateur graphique Calamares :

### A. Sélection du Disque & Partitionnement Manuel
- **Disque Windows (`nvme1n1`)** : **NE PAS TOUCHER**. Ne rien supprimer, ne rien formater sur ce disque.
- **Disque Linux (`nvme0n1` ~477 Go)** :
  1. Supprimer toutes les partitions existantes sur `nvme0n1` (l'ancienne ESP 100 Mo, la partition `Games` 177 Go, et l'ancienne partition racine 300 Go).
  2. Créer une nouvelle partition ESP :
     - **Taille** : 1000 Mo (1 Go)
     - **Système de fichiers** : `FAT32`
     - **Point de montage** : `/boot/efi`
     - **Drapeaux** : `boot`, `esp`
  3. Créer la partition système principale :
     - **Taille** : Tout l'espace restant (~476 Go)
     - **Système de fichiers** : `Btrfs`
     - **Point de montage** : `/`
     - Calamares crée automatiquement les sous-volumes `@` (racine) et `@home` (données utilisateur), ainsi que `@cache` et `@log`.

### B. Choix du Chargeur de Démarrage (Bootloader)
- Sélectionner **GRUB** dans Calamares.
- Après l'installation, l'intégration **`grub-btrfs`** permettra de lister et de démarrer directement sur les snapshots Btrfs depuis l'écran GRUB.

---

## 2. Procédure de Restauration Post-Premier Boot

Une fois le premier démarrage sur le nouvel EndeavourOS effectué :

### Étape 1 : Connexion au stockage externe et récupération d'Admin_OS
Brancher le disque externe de sauvegarde :
```bash
cp -r /run/media/charles/<DRIVE>/Admin_OS ~/Projects/Personal/
cd ~/Projects/Personal/Admin_OS
```

### Étape 2 : Réinstallation des Paquets
1. **Paquets officiels / natifs** :
   ```bash
   sudo pacman -Syu
   sudo pacman -S --needed - < inventory/latest/pkglist-native.txt
   ```
2. **Paquets AUR (yay)** :
   ```bash
   yay -S --needed - < inventory/latest/pkglist-aur.txt
   ```
3. **Paquets Flatpak** (si applicables) :
   ```bash
   if [ -f inventory/latest/flatpaks.txt ]; then
       awk '{print $1}' inventory/latest/flatpaks.txt | xargs flatpak install -y
   fi
   ```

### Étape 3 : Restauration des Configurations Utilisateur & Dotfiles
```bash
# Restauration des configurations depuis la sauvegarde externe
rsync -av /run/media/charles/<DRIVE>/EndeavourOS_Backup_*/configs/.config/ ~/.config/
rsync -av /run/media/charles/<DRIVE>/EndeavourOS_Backup_*/configs/dots-hyprland/ ~/dots-hyprland/
rsync -av /run/media/charles/<DRIVE>/EndeavourOS_Backup_*/configs/.gemini/ ~/.gemini/

# Restauration des profils shell
cp /run/media/charles/<DRIVE>/EndeavourOS_Backup_*/configs/.zshrc ~/.zshrc
cp /run/media/charles/<DRIVE>/EndeavourOS_Backup_*/configs/.bashrc ~/.bashrc
```

### Étape 4 : Réactivation des Services Systemd
Réactiver les services inventoriés :
```bash
# Services système
while read -r service _; do
    sudo systemctl enable "$service" 2>/dev/null || true
done < inventory/latest/systemd-enabled-system.txt

# Services utilisateur
while read -r service _; do
    systemctl --user enable "$service" 2>/dev/null || true
done < inventory/latest/systemd-enabled-user.txt
```

### Étape 5 : Restauration des Secrets & Clés
Suivre le guide sécurisé dans `docs/secrets-checklist.md` pour restaurer les clés SSH, GPG et trousseaux avec les permissions adéquates (`chmod 700 ~/.ssh`, `chmod 600 ~/.ssh/id_*`).

### Étape 6 : Téléchargement des Modèles IA Ollama
```bash
if [ -f inventory/latest/ollama-models.txt ]; then
    awk 'NR>1 {print $1}' inventory/latest/ollama-models.txt | while read -r model; do
        [ -n "$model" ] && ollama pull "$model"
    done
fi
```
