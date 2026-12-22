# Alternative : la version Ubuntu 24 (sans OpenSSL 1.1)

[English](alternative-ubuntu24.md) | **Français**

> **Non essayée sur nos nœuds.** Cette page rassemble ce qu'on sait pour permettre de l'essayer avec prudence. Les retours du forum Proxmox sous Proxmox 9 sont partagés : elle fonctionne chez certains, et d'autres signalent des problèmes de démarrage.

## Pourquoi s'y intéresser

| | Version Debian 11 (utilisée ici) | Version Ubuntu 24 |
|---|---|---|
| Fichier | `dcism_5.4.0.0-3646.debian11_amd64.deb` | `dcism_5.4.0.0-3646.ubuntu24_amd64.deb` |
| SHA-256 | `c7c51915…6b253a263` | `297b3217ef0e7372262d1592d0720f1d13825bcbbfa537bba4482307381c7a09` |
| Taille (.deb / installé) | 3,6 Mo / 24 Mo | 1,5 Mo / 8,7 Mo |
| `Depends` | `libcurl4, usbutils, dcism-osc` | `libcurl4t64, usbutils, dcism-osc` |
| OpenSSL | **1.1** (`libssl.so.1.1`, `libcrypto.so.1.1`) → demande `libssl1.1` de Debian 11 | **3** (`libssl.so.3`, `libcrypto.so.3`), déjà présent sur Proxmox 9 |
| curl | `libcurl.so.4` (variante OpenSSL) | `libcurl-gnutls.so.4` (`libcurl3t64-gnutls`, présent sur Proxmox 9) |
| Proxmox 8 / Debian 12 | fonctionne (avec `libssl1.1`) | **ne s'installe pas** (`libcurl4t64` n'existe pas) |
| Proxmox 9 / Debian 13 | fonctionne, éprouvée sur 3 nœuds | dépendances satisfaites, fonctionnement non vérifié |

Le `dcism-osc` 7.4.0.0 livré avec le lot Ubuntu 24 est **un fichier différent** de celui utilisé ici, malgré le même numéro de version :

| `dcism-osc_7.4.0.0_amd64.deb` | Taille | SHA-256 |
|---|---|---|
| livré avec la version Debian 11 (utilisé) | 8 685 100 octets | `9138b1d8d40b718768d8c09ca6e46fb28392c64d416ddec210842a42555846e5` |
| livré avec la version Ubuntu 24 | 9 279 320 octets | `713a0a9071ca0a28ebcf6ada780fa5cec3ddebd336b3c6fa7be4c39bac7b87a6` |

## L'examiner sans l'installer

```bash
T=$(mktemp -d)
dpkg-deb -f dcism_5.4.0.0-3646.ubuntu24_amd64.deb Version Depends Installed-Size
dpkg-deb -x dcism_5.4.0.0-3646.ubuntu24_amd64.deb "$T"
objdump -p "$T/opt/dell/srvadmin/iSM/sbin/dsm_ism_srvmgrd" | grep NEEDED
ldd "$T/opt/dell/srvadmin/iSM/sbin/dsm_ism_srvmgrd" | grep "not found"   # rien d'attendu sur Proxmox 9
rm -rf "$T"
```

## L'essayer avec prudence (procédure proposée, non essayée)

Sur **un seul** nœud, de préférence pas celui qui porte votre routeur ou vos DNS, avec un accès à la console virtuelle de l'iDRAC en cas de problème :

```bash
# 0. faire une sauvegarde, et vérifier que la console virtuelle de l'iDRAC fonctionne
# 1. retirer la version Debian 11 (si elle est installée)
systemctl stop dcismeng
apt-get remove -y dcism dcism-osc
# 2. installer la version Ubuntu 24 avec son propre dcism-osc
apt-get install -y ./dcism-osc_7.4.0.0_amd64.deb ./dcism_5.4.0.0-3646.ubuntu24_amd64.deb
systemctl enable --now dcismeng
journalctl -u dcismeng -f            # on attend ISM0047 puis ISM0004
# 3. redémarrer, et vérifier que le nœud démarre normalement et que l'iSM se reconnecte
```

**Retour arrière :** `apt-get remove -y dcism dcism-osc`, puis réinstaller la version Debian 11 (`./scripts/install-ism.sh`).

Si le nœud ne démarre plus normalement après cela, ce qui est le problème signalé sur les forums, démarrez par la console virtuelle de l'iDRAC en mode de secours et retirez les paquets.

Si vous l'essayez, merci de partager le résultat (fonctionne ou non, version de Proxmox, noyau, serveur, iDRAC) dans un signalement (« issue »).
