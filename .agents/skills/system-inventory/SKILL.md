---
name: system-inventory
description: Procédure d'inventaire complet en lecture seule du système (EndeavourOS/Arch Linux) avant réinstallation. Génère des instantanés horodatés des paquets, services, dépôts, matériel et métadonnées de configuration.
---

# Skill : System Inventory (Inventaire Système Read-Only)

Cette compétence permet à l'agent d'auditer et d'enregistrer l'état exact du système actuel sans altérer aucun fichier hôte.

## Règle de Sécurité Cardinal
- Toutes les opérations de cette skill sont **strictement en lecture seule** (`Read-Only`).
- Aucun fichier de clé privée, mot de passe ou jeton secret ne doit être affiché ou copié dans le dossier `inventory/`.
- Les sorties sont systématiquement enregistrées dans `inventory/<YYYYMMDD_HHMMSS>/`.

---

## 1. Données Collectées par Catégorie

### A. Gestion des Paquets (Arch / EndeavourOS)
1. **Paquets natifs explicitement installés** :
   ```bash
   pacman -Qqen > inventory/<timestamp>/pkglist-native.txt
   ```
2. **Paquets AUR explicitement installés** (via yay / paru) :
   ```bash
   pacman -Qqem > inventory/<timestamp>/pkglist-aur.txt
   ```
3. **Paquets Flatpak** :
   ```bash
   flatpak list --app --columns=application,version,branch,origin > inventory/<timestamp>/flatpaks.txt 2>/dev/null || true
   ```
4. **Dépôts de paquets actifs et miroirs** :
   ```bash
   grep -v '^[[:space:]]*#' /etc/pacman.conf | grep -v '^[[:space:]]*$' > inventory/<timestamp>/pacman-repos.txt
   ```

### B. Fichiers de Configuration Modifiés dans `/etc`
Détection des fichiers `/etc` modifiés par rapport aux paquets officiels :
```bash
pacman -Qii | awk '/^MODIFIED/ {print $2}' > inventory/<timestamp>/modified-etc-files.txt
```

### C. Services & Timers Systemd
1. **Services système activés** :
   ```bash
   systemctl list-unit-files --state=enabled --no-pager --no-legend > inventory/<timestamp>/systemd-enabled-system.txt
   ```
2. **Services utilisateur activés** :
   ```bash
   systemctl --user list-unit-files --state=enabled --no-pager --no-legend > inventory/<timestamp>/systemd-enabled-user.txt
   ```
3. **Timers actifs** :
   ```bash
   systemctl list-timers --all --no-pager > inventory/<timestamp>/systemd-timers.txt
   ```

### D. Matériel, Pilotes & Périphériques
1. **CPU, RAM & GPU** :
   ```bash
   inxi -b > inventory/<timestamp>/hardware-summary.txt 2>/dev/null || lscpu > inventory/<timestamp>/hardware-summary.txt
   lspci -k | grep -EA3 -i '(vga|3d|display)' > inventory/<timestamp>/gpu-drivers.txt
   ```
2. **Périphériques USB & Audio** :
   ```bash
   lsusb > inventory/<timestamp>/usb-devices.txt
   wpctl status > inventory/<timestamp>/audio-pipewire.txt 2>/dev/null || true
   ```

### E. Disques, Partitions, UUID & Entrées Boot EFI
1. **Arborescence disques et points de montage** :
   ```bash
   lsblk -o NAME,SIZE,FSTYPE,LABEL,UUID,MOUNTPOINTS > inventory/<timestamp>/lsblk-layout.txt
   ```
2. **Montages actuels (`/etc/fstab`)** :
   ```bash
   cat /etc/fstab > inventory/<timestamp>/fstab.txt
   ```
3. **Entrées EFI NVRAM** :
   ```bash
   efibootmgr -v > inventory/<timestamp>/efibootmgr.txt 2>/dev/null || true
   ```

### F. Environnement Utilisateur & Outils Locaux
1. **Shell, groupes et utilisateur** :
   ```bash
   echo "USER: $USER | SHELL: $SHELL" > inventory/<timestamp>/user-environment.txt
   groups >> inventory/<timestamp>/user-environment.txt
   ```
2. **Modèles IA Ollama installés** (noms et tailles sans les poids) :
   ```bash
   ollama list > inventory/<timestamp>/ollama-models.txt 2>/dev/null || true
   ```
3. **Polices personnalisées installées** :
   ```bash
   fc-list : family | sort -u > inventory/<timestamp>/fonts.txt
   ```
4. **Volumes des dossiers personnels** :
   ```bash
   du -sh ~/Projects ~/Documents ~/Images ~/Vidéos ~/Musique ~/Téléchargements 2>/dev/null > inventory/<timestamp>/home-sizes.txt || true
   ```

---

## 2. Utilisation du Script Automatisé

Un script prêt à l'emploi est disponible dans `scripts/collect.sh`.

```bash
# Lancement de l'inventaire complet
.agents/skills/system-inventory/scripts/collect.sh
```

Le script produit un rapport de synthèse lisible `inventory/<timestamp>/INVENTORY_SUMMARY.md`.
