# Paquets

[English](README.md) | **Français**

| Fichier | Version | Origine | Licence |
|---|---|---|---|
| `libssl1.1_1.1.1w-0+deb11u1_amd64.deb` | 1.1.1w-0+deb11u1 | Debian 11, `https://deb.debian.org/debian/pool/main/o/openssl/` (empreinte identique à l'index `bullseye/main/binary-amd64/Packages`) | OpenSSL / SSLeay |
| `dcism-osc_7.4.0.0_amd64.deb` | 7.4.0.0 | Dell, livré avec l'iSM 5.4.0 | Dell, propriétaire |
| `dcism_5.4.0.0-3646.debian11_amd64.deb` | 5.4.0.0-3646.debian11 | Dell, iSM 5.4.0 pour Debian 11 | Dell, propriétaire |

Empreintes SHA-256 dans [SHA256SUMS](SHA256SUMS). Vérification :

```bash
cd packages && sha256sum -c SHA256SUMS
```

Pour obtenir les paquets Dell, téléchargez l'iDRAC Service Module 5.4.0 pour Debian 11 sur le site de support Dell (page « Pilotes et téléchargements » de votre serveur), placez les deux `.deb` dans ce dossier et vérifiez leurs empreintes. `scripts/install-ism.sh` télécharge lui-même `libssl1.1` depuis Debian s'il manque.

> **Les paquets Dell ne sont pas inclus dans ce dépôt** (licence propriétaire Dell). Téléchargez-les chez Dell comme indiqué ci-dessus. **S'ils venaient à disparaître du site de Dell, merci d'ouvrir un signalement (« issue »)** sur ce dépôt : une solution sera envisagée à ce moment-là.
