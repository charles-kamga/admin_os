# 🚀 Guide de Restauration Rapide — Premier Démarrage (EndeavourOS)

Ce guide vous permet de **retrouver Antigravity et l'intégralité de vos projets et configurations en moins de 2 minutes** dès votre premier démarrage sur le nouvel OS propre.

---

## Étape 1 : Connexion Internet & Installation d'Antigravity

Ouvrez un terminal sur votre nouvelle session et lancez l'installation d'Antigravity via `yay` (inclus par défaut sur EndeavourOS) :

```bash
yay -S --needed antigravity antigravity-cli
```

---

## Étape 2 : Brancher ce Disque Externe & Lancer la Restauration

1. Branchez ce disque SSD externe.
2. Repérez son point de montage (généralement dans `/run/media/charles/Games1/` ou similaire).
3. Rendez-vous dans le dossier de sauvegarde et lancez le script automatisé :

```bash
# Se placer dans le dossier de sauvegarde du disque externe
cd /run/media/charles/*/Backup/EndeavourOS_PreReinstall_20261108/

# Exécuter le script de restauration
./restore_antigravity.sh
```

### Ce que ce script fait automatiquement :
- Restaure l'état complet d'Antigravity dans `~/.gemini/` (cerveau, conversations, mémoire, historique, vos compétences personnalisées et votre session Google).
- Restaure le projet `Admin_OS` dans `~/Projects/Personal/Admin_OS/`.

---

## Étape 3 : Lancer Antigravity

Dans votre terminal ou votre lanceur d'applications :

```bash
antigravity
```

> **Résultat immédiat** : Antigravity s'ouvre avec l'intégralité du contexte, nos conversations précédentes, l'inventaire de vos préférences Hyprland et la liste de tous vos paquets. Vous pouvez immédiatement reprendre la discussion ici !

---

## Étape 4 : Restaurer vos Clés Privées SSH

Pour retrouver instantanément vos accès Git (comptes `charles-kamga` et `rogerEliot`) :

```bash
# Depuis le dossier du disque externe
cp -r ssh-keys ~/.ssh
chmod 700 ~/.ssh
chmod 600 ~/.ssh/id_*
chmod 644 ~/.ssh/*.pub ~/.ssh/known_hosts ~/.ssh/config 2>/dev/null || true
```

---

## 📌 Où trouver vos autres données sur ce disque externe ?

Dans ce même dossier (`EndeavourOS_PreReinstall_20261108/`) :
- **`Projects/`** : L'ensemble de vos projets de dev (y compris les fichiers `.env`).
- **`Documents/`**, **`Images/`**, **`Musique/`**, **`Vidéos/`** : Vos fichiers personnels.
- **`dots-hyprland/`** & **`configs/.config/`** : Vos anciennes configurations graphiques.
- **`hyprland-customizations.md`** : L'inventaire de tous vos réglages Hyprland pour configurer votre nouvel environnement.
