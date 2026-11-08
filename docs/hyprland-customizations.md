# Inventaire Exhaustif des Préférences & Personnalisations Hyprland

Ce document récapitule l'intégralité des ajustements, raccourcis, règles matérielles et scripts sur-mesure ajoutés à l'environnement Hyprland (`dots-hyprland` / `illogical-impulse`).

Ce guide sert de référence absolue pour reproduire vos préférences actuelles, que vous conserviez cette configuration ou que vous choisissiez un autre environnement Hyprland (ex: ML4W, Hyprdots, config manuelle) sur le nouveau système.

---

## 1. Corrections Matérielles & Curseur (Dual-GPU Intel + NVIDIA)

Ces options sont cruciales sur votre matériel pour éviter les bugs d'affichage de curseur (curseur fantôme ou invisible) :

- **Curseur logiciel forcé (Aquamarine / Wayland)** :
  - `AQ_NO_HARDWARE_CURSORS = 1`
  - `WLR_NO_HARDWARE_CURSORS = 1`
  - Dans la config Hyprland : `cursor:no_hardware_cursors = true`
- **Thème et taille du curseur** :
  - Thème : `Bibata-Modern-Classic`
  - Taille : `24`
  - Variables exportées : `XCURSOR_THEME`, `HYPRCURSOR_THEME`, `XCURSOR_SIZE=24`, `HYPRCURSOR_SIZE=24`
- **Purge du curseur fantôme au démarrage (`execs.lua`)** :
  - Un cycle rapide DPMS (extinction/rallumage de 0.2s) est exécuté au lancement de Hyprland pour réinitialiser le plan curseur DRM du greeter SDDM :
    ```bash
    hyprctl dispatch 'hl.dsp.dpms({ action = "disable" })' && sleep 0.2 && hyprctl dispatch 'hl.dsp.dpms({ action = "enable" })'
    hyprctl setcursor Bibata-Modern-Classic 24
    ```

---

## 2. Clavier & Disposition

- **Disposition** : US International avec touches AltGr :
  - `kb_layout = "us"`
  - `kb_variant = "altgr-intl"`

---

## 3. Raccourcis Clavier Spécifiques (`keybinds.lua`)

| Combinaison | Action déclenchée | Description |
|---|---|---|
| `SUPER + Espace` | `handy --toggle-transcription` | Dictée vocale Speech-to-Text (Handy) |
| `SUPER + SHIFT + Espace` | `handy --toggle-post-process` | Dictée vocale Handy avec post-traitement |
| `CTRL + SHIFT + SUPER + W` | `~/Documents/Work/DarwinX_neighbour/scripts/toggle_darwinx.sh` | Assistant DarwinX Neighbour |
| `CTRL + SUPER + ALT + /` | `xdg-open ~/.config/hypr/custom/keybinds.lua` | Raccourci rapide pour éditer les binds |
| `Fermeture capot PC` | `~/.config/hypr/custom/scripts/handle_lid.sh close` | Éteint l'écran interne sans mise en veille |
| `Ouverture capot PC` | `~/.config/hypr/custom/scripts/handle_lid.sh open` | Rallume l'écran interne |

---

## 4. Règles de Fenêtres Personnalisées (`rules.lua`)

1. **Opacité par défaut des fenêtres** :
   ```lua
   hl.window_rule({ match = { class = ".*" }, opacity = "0.99 1.00" })
   ```
2. **Règles optimisées pour LocalChess (PySide6)** :
   Empêche tout flou ou latence Wayland sur le jeu d'échecs :
   ```lua
   hl.window_rule({ match = { class = "^(localchess)$" }, opacity = "1.00 1.00" })
   hl.window_rule({ match = { class = "^(localchess)$" }, opaque = true })
   hl.window_rule({ match = { class = "^(localchess)$" }, no_blur = true })
   hl.window_rule({ match = { class = "^(localchess)$" }, no_shadow = true })
   ```

---

## 5. Scripts Utilitaires Créés (`~/.config/hypr/custom/scripts/`)

- **`handle_lid.sh`** :
  - En mode écran unique : éteint l'affichage (DPMS off) pour économiser la batterie tout en laissant les processus tourner (téléchargements, musique, compilations).
  - En mode multi-écrans (Clamshell) : désactive uniquement l'écran `eDP-1` et bascule l'affichage sur l'écran externe.
- **`toggle_caffeine.sh`** :
  - Tue ou relance `hypridle` avec notification de bureau pour empêcher la mise en veille automatique lors de longues sessions ou téléchargements.
- **`customize_windows.py`** & **`customize_bar.py`** :
  - Outils Python interactifs pour ajuster le style des fenêtres et de la barre.
- **`restore_config_backup.sh`** :
  - Script de secours pour restaurer `~/.config/illogical-impulse/config.json.bak` et relancer Quickshell (`qs -c ii`).

---

## 6. Intégration Shell & Démarrage Automatique (`~/.config/zshrc.d/`)

- **Démarrage auto sur TTY1 (`auto-Hypr.sh`)** :
  ```bash
  if [ -z "$DISPLAY" ] && [ "$XDG_VTNR" -eq 1 ]; then
    mkdir -p ~/.cache
    exec start-hyprland > ~/.cache/hyprland.log 2>&1
  fi
  ```
- **Alias personnalisés (`custom_aliases.zsh`)** :
  ```bash
  alias winOpp='python3 ~/.config/hypr/custom/scripts/customize_windows.py'
  alias barOpp='python3 ~/.config/hypr/custom/scripts/customize_bar.py'
  ```
- **Raccourcis d'édition Zsh (`shortcuts.zsh`)** :
  - `Ctrl + H` : suppression du mot précédent (`backward-kill-word`)
  - `Ctrl + Z` : annuler (`undo`)

---

## 7. Préférences Graphiques & Widgets Quickshell (`illogical-impulse/config.json`)

- **Typographie** :
  - Interface principale & Titres : `Google Sans Flex`
  - Police expressive : `Space Grotesk`
  - Monospace & Icônes Nerd : `JetBrains Mono NF`
  - Lecture : `Readex Pro`
- **Effets visuels** :
  - Faux arrondis d'écran : `2`
  - Transparence fond : `0.11`
  - Transparence contenu : `0.57`
  - Palette : `scheme-content`
- **Widgets de Bureau** :
  - Horloge : Style « Cookie » à 14 côtés avec date intégrée, centré à l'écran.
  - Raccourci IA Sidebar : Modèle OpenRouter `deepseek/deepseek-r1-distill-llama-70b:free`.
- **Performances Jeux** :
  - `direct_scanout = 1` activé pour réduire la latence sur les jeux plein écran.
