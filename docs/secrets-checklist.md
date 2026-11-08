# Checklist d'Export Manuel des Secrets — Admin_OS

Conformément à la règle de **zéro fuite de secrets**, ces étapes sont réalisées **manuellement par l'utilisateur** sans intervention de l'agent, garantissant qu'aucune clé privée ou mot de passe n'apparaît dans les journaux ou artefacts.

---

## 1. Clés SSH (`~/.ssh`)

### Ce qui existe typiquement :
- Paires de clés : `id_ed25519`, `id_rsa`, `known_hosts`, `config`

### Commande d'archivage chiffré recommandée :
Depuis votre terminal personnel :
```bash
# Créer une archive chiffrée avec mot de passe (via GPG ou 7z)
cd ~
tar -czf - .ssh | gpg -c --no-symkey-cache -o /run/media/charles/<DRIVE>/secrets-ssh.tar.gz.gpg
```
> *Un mot de passe fort vous sera demandé pour chiffrer l'archive.*

### Restauration post-installation :
```bash
cd ~
gpg -d /run/media/charles/<DRIVE>/secrets-ssh.tar.gz.gpg | tar -xzf -
chmod 700 ~/.ssh
chmod 600 ~/.ssh/id_*
chmod 644 ~/.ssh/*.pub ~/.ssh/known_hosts ~/.ssh/config 2>/dev/null || true
```

---

## 2. Clés GPG (`~/.gnupg`)

### Export des clés privées et publiques :
```bash
# Lister vos clés
gpg --list-secret-keys --keyid-format LONG

# Exporter vos clés publiques et privées vers un fichier protégé
gpg --armor --export-secret-keys > /tmp/my-private-keys.asc
gpg --armor --export > /tmp/my-public-keys.asc
gpg --export-ownertrust > /tmp/ownertrust.txt

# Chiffrer le tout sur votre support externe
tar -czf - -C /tmp my-private-keys.asc my-public-keys.asc ownertrust.txt | gpg -c -o /run/media/charles/<DRIVE>/secrets-gpg.tar.gz.gpg

# Nettoyer /tmp
rm /tmp/my-private-keys.asc /tmp/my-public-keys.asc /tmp/ownertrust.txt
```

### Restauration post-installation :
```bash
gpg -d /run/media/charles/<DRIVE>/secrets-gpg.tar.gz.gpg | tar -xzf - -C /tmp
gpg --import /tmp/my-public-keys.asc
gpg --import /tmp/my-private-keys.asc
gpg --import-ownertrust /tmp/ownertrust.txt
rm /tmp/my-private-keys.asc /tmp/my-public-keys.asc /tmp/ownertrust.txt
```

---

## 3. Configuration Cloud Rclone (`~/.config/rclone/rclone.conf`)

Contient les jetons OAuth Google Drive.
```bash
# Copier directement le fichier chiffré vers votre support externe
gpg -c /home/charles/.config/rclone/rclone.conf
cp /home/charles/.config/rclone/rclone.conf.gpg /run/media/charles/<DRIVE>/
rm /home/charles/.config/rclone/rclone.conf.gpg
```

### Restauration post-installation :
```bash
mkdir -p ~/.config/rclone
gpg -d /run/media/charles/<DRIVE>/rclone.conf.gpg > ~/.config/rclone/rclone.conf
chmod 600 ~/.config/rclone/rclone.conf
```

---

## 4. Trousseaux de Mots de Passe & Profils Web
- **Navigateurs** : Vérifier que la synchronisation Firefox Sync / Brave Sync / Google Chrome est active pour retrouver marque-pages et sessions sans transférer manuellement les dossiers de profils lourds.
- **Gestionnaire de mots de passe** : Si vous utilisez Bitwarden, KeePassXC ou 1Password, vérifier que vous disposez de votre mot de passe maître et de vos codes de secours 2FA hors de la machine.
