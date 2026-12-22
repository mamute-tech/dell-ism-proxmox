# Dell iDRAC Service Module (iSM) sur Proxmox VE 9 (Debian 13)

[English](README.md) | **Français**

Installer et faire fonctionner le **Dell iDRAC Service Module (iSM) 5.4.0** sur des hyperviseurs **Proxmox VE 9.x** (base Debian 13 « trixie »), système que Dell ne prend pas en charge.

## En bref

- Paquet utilisé : **iSM 5.4.0 pour Debian 11** (`dcism_5.4.0.0-3646.debian11_amd64.deb`) + son collecteur `dcism-osc` 7.4.0.0.
- Seule dépendance manquante sur Debian 12 **et** 13 : **OpenSSL 1.1** (`libcrypto.so.1.1`). On installe `libssl1.1` 1.1.1w de Debian 11, à côté d'OpenSSL 3, sans le remplacer.
- **OMSA (OpenManage Server Administrator) n'est pas nécessaire.**
- Fonctionne sur **trois nœuds** :
  - deux R230 et un R730, tous en iDRAC 8 Enterprise ;
  - redémarrages compris ;
  - pare-feu Proxmox actif ou non ;
  - mise à niveau **Proxmox 8 → 9** passée sans rien réinstaller.

## Documentation

| Document | Contenu |
|---|---|
| [docs/depannage.md](docs/depannage.md) | erreurs rencontrées, messages exacts, remèdes |
| [docs/messages.fr.md](docs/messages.fr.md) | tous les messages `ISM00xx` rencontrés, leur sens, enchaînements normaux et problématiques |
| [docs/fonctionnement.md](docs/fonctionnement.md) | liaison USB interne, fichiers installés, unité du service, règle udev, bibliothèques, durées |
| [docs/faq.fr.md](docs/faq.fr.md) | Proxmox 8, mise à niveau 8 → 9, autres générations d'iDRAC, licence, OMSA, grappe, pare-feu, OpenSSL 1.1 |
| [docs/alternative-ubuntu24.fr.md](docs/alternative-ubuntu24.fr.md) | la version Ubuntu 24 liée à OpenSSL 3 (non essayée ici), comment l'essayer avec prudence |
| [docs/racadm.fr.md](docs/racadm.fr.md) | commandes iDRAC utiles, connexion SSH par clé |
| [scripts/collect-diagnostics.sh](scripts/collect-diagnostics.sh) | rassemble tout ce qui est utile pour un signalement, en masquant nom d'hôte, MAC, adresses IP et numéros de série |

## Matériel et logiciels testés

### Serveurs

| Nœud | Serveur | BIOS | iDRAC | Licence | Micrologiciel iDRAC | Contrôleur disques |
|---|---|---|---|---|---|---|
| A | Dell PowerEdge **R230** (13e génération, chipset C236) | 2.20.0 | **iDRAC 8** | Enterprise | 2.86.86.86 | PERC H330 Adapter (25.5.9.0001) |
| B | Dell PowerEdge **R230** | 2.20.0 | **iDRAC 8** | Enterprise | 2.86.86.86 | — |
| C | Dell PowerEdge **R730** | 2.13.0 | **iDRAC 8** | Enterprise | 2.86.86.86 | — |

2.86.86.86 est la dernière version du micrologiciel de l'iDRAC 8.

La carte réseau virtuelle de l'iDRAC apparaît côté hôte comme le périphérique USB `413c:a102` (« Dell Computer Corp. iDRAC Virtual NIC »), derrière le concentrateur `413c:a001`.

### Système

| Élément | Version |
|---|---|
| Proxmox VE | 9.3.1 (`pve-manager/9.3.1/4cbab754a7da645d`) |
| Debian | 13 « trixie » (`base-files` 13.8+deb13u8) |
| Noyau | 7.0.14-36-pve |
| `libcurl4t64` (fournit `libcurl4`) | 8.14.1-2+deb13u7 |
| `usbutils` | 1:018-2 |

### Paquets installés

| Paquet | Version | SHA-256 |
|---|---|---|
| `libssl1.1` | 1.1.1w-0+deb11u1 | `aadf8b4b197335645b230c2839b4517aa444fd2e8f434e5438c48a18857988f7` |
| `dcism-osc` | 7.4.0.0 | `9138b1d8d40b718768d8c09ca6e46fb28392c64d416ddec210842a42555846e5` |
| `dcism` | 5.4.0.0-3646.debian11 | `c7c519155208cd7624f8257eb76a6274902411a2baa85bcd0dfe0606b253a263` |

`dcism` dépend de `libcurl4, usbutils, dcism-osc` et occupe environ 24 Mo installé. En fonctionnement, le service `dsm_ism_srvmgrd` occupe environ 18 Mo de mémoire. Il n'ouvre aucun port réseau.

## Historique et retours d'expérience

### Nœud A : installé sous Proxmox 8, conservé sous Proxmox 9

| Date | Événement |
|---|---|
| 15/02/2025 | Installation de Proxmox VE 8.3.0 (Debian 12) |
| 16/03/2025 18:01 | Installation de `dcism` 5.4.0 (Debian 11) et `dcism-osc` 7.4.0 |
| 16/03/2025 18:07 et 19:02 | Le service démarre puis s'arrête aussitôt (`dcismeng.service: Deactivated successfully`) : **OpenSSL 1.1 manquant, déjà sous Debian 12** |
| 16/03/2025 18:53 | Installation d'OMSA 11.1 (`srvadmin-*`), sans effet sur ce problème |
| 16/03/2025 19:21 | Installation de `libssl1.1` 1.1.1w (Debian 11) → l'iSM fonctionne |
| 04/04/2025 | Un démarrage en « Limited Functionality Mode » (`ISM0006`, `ISM0057`), revenu à la normale au démarrage suivant sans intervention |
| 14/12/2026 | Mise à niveau Proxmox 8.3.5 → 8.4.21 → **9.3.1** (Debian 12 → 13) : **l'iSM continue de fonctionner sans réinstallation** |
| 22/12/2026 | OMSA retiré (`apt-get remove "srvadmin-*"`) : l'iSM se reconnecte normalement |

Bilan des démarrages journalisés depuis l'installation : **26 réussis, 3 sans connexion**. Deux de ces trois échecs datent du jour de l'installation, avant l'ajout d'OpenSSL 1.1. Le troisième est l'incident ponctuel d'avril 2025. Depuis le passage à Proxmox 9, tous les démarrages ont réussi.

### Nœud C : installation neuve sous Proxmox 9

1. L'installation de `dcism` sans `libssl1.1` se termine « avec succès », mais avec ces erreurs, et le service reste `inactive` :

   ```
   Setting up dcism (5.4.0.0-3646.debian11) ...
   Created symlink '/etc/systemd/system/multi-user.target.wants/dcismeng.service' → '/usr/lib/systemd/system/dcismeng.service'.
   /opt/dell/srvadmin/iSM/bin/Invoke-iSMPKIHelper: error while loading shared libraries: libcrypto.so.1.1: cannot open shared object file: No such file or directory
   /var/lib/dpkg/info/dcism.postinst: line 185: [: -eq: unary operator expected
   /opt/dell/srvadmin/iSM/bin/Invoke-iSMPKIHelper: error while loading shared libraries: libcrypto.so.1.1: cannot open shared object file: No such file or directory
   /var/lib/dpkg/info/dcism.postinst: line 233: [: -eq: unary operator expected
   /opt/dell/srvadmin/iSM/lib64/dcism/ismmutlogger: error while loading shared libraries: libcrypto.so.1.1: cannot open shared object file: No such file or directory
   ```

2. On installe ensuite `libssl1.1`, puis on réinstalle `dcism` pour relancer sa configuration. L'iSM se connecte en un peu plus d'une minute :

   ```
   The iDRAC Service Module is started on the operating system (OS) of server.
   The iDRAC Service Module is currently enabling the OS to iDRAC Pass-through in the USB NIC mode.
   The iDRAC Service Module (iSM) successfully connected with iDRAC using IPv4 protocol.
   The iDRAC Service Module has successfully started communication with iDRAC.
   ```

3. L'iSM active lui-même la liaison côté iDRAC :
   - `iDRAC.OS-BMC.AdminState` passe de `Disabled` à `Enabled` ;
   - le mode est `usb-p2p` ;
   - l'iDRAC prend `169.254.0.1` et l'hôte `169.254.0.2/16`, sur l'interface `idrac`.

4. Après un redémarrage complet du serveur, le service démarre, se connecte et repasse en `Running` côté iDRAC, sans intervention.

### Nœud B : reste d'un ancien iSM 4.1

En suivant `scripts/install-ism.sh`, l'installation se fait sans aucune erreur. Mais l'iSM reste en « Limited Functionality Mode » :

```
The iDRAC Service Module is running with Limited Functionality Mode hence some features are unavailable. Possible reasons are: 1) OS-to-BMC Passthrough setting in iDRAC is disabled 2) USBNIC interface on the host OS does not have a configured IP address.
```

Les symptômes :
- `ping 169.254.0.1` échoue, et `ip neigh` affiche `169.254.0.1 INCOMPLETE` ;
- l'iDRAC affiche `ServiceModuleState=Not Running` et `ServiceModuleVersion=4.1.0.0`. C'est un reste d'une ancienne installation de l'iSM, oubliée sur ce serveur.

Le remède est de désactiver puis réactiver la liaison côté iDRAC, puis de redémarrer l'iSM. Voir [docs/depannage.md](docs/depannage.md). La connexion s'établit alors **en IPv6** (adresse de lien local), et l'iDRAC affiche `Running` en version 5.4.0.0.

Ce nœud a le **pare-feu Proxmox activé** (politique entrante `DROP` au niveau du centre de données). Aucune règle n'a été nécessaire.

## Installation

### Prérequis

- Un nœud Proxmox VE 9.x et un accès `root`.
- iDRAC 8 avec licence Express ou Enterprise (testé en Enterprise) et micrologiciel récent. Rien à activer à la main côté iDRAC.
- Les trois paquets dans [packages/](packages/). `libssl1.1` est inclus (et téléchargé depuis Debian par le script s'il manque). **Les deux paquets Dell ne sont pas inclus** : téléchargez l'iDRAC Service Module 5.4.0 pour Debian 11 chez Dell et vérifiez-le avec `packages/SHA256SUMS`, voir [packages/README.fr.md](packages/README.fr.md). S'ils venaient à disparaître du site de Dell, merci d'ouvrir un signalement (« issue »).

### Avec le script

```bash
git clone <ce dépôt> ism-proxmox && cd ism-proxmox
chmod +x scripts/*.sh
./scripts/install-ism.sh
```

Le script :
1. vérifie les empreintes ;
2. installe OpenSSL 1.1 en premier ;
3. installe ou réinstalle l'iSM ;
4. démarre le service ;
5. attend jusqu'à 3 minutes la connexion à l'iDRAC.

Il s'arrête avec le code 2 si la connexion ne vient pas. Dans ce cas, voir [docs/depannage.md](docs/depannage.md).

### À la main

```bash
cd packages
sha256sum -c SHA256SUMS
apt-get install -y ./libssl1.1_1.1.1w-0+deb11u1_amd64.deb                                   # d'abord
apt-get install -y ./dcism-osc_7.4.0.0_amd64.deb ./dcism_5.4.0.0-3646.debian11_amd64.deb
systemctl enable --now dcismeng
```

**L'ordre compte.** Si l'iSM a été installé avant OpenSSL 1.1, il faut le réinstaller : `apt-get install -y --reinstall ./dcism_5.4.0.0-3646.debian11_amd64.deb`, puis `systemctl restart dcismeng`.

## Vérification

```bash
./scripts/check-ism.sh
```

Sur l'iDRAC, en SSH :

```
racadm get iDRAC.ServiceModule      # ServiceModuleState=Running, ServiceModuleVersion=5.4.0.0
racadm get iDRAC.OS-BMC             # AdminState=Enabled, PTMode=usb-p2p
racadm get System.ServerOS          # HostName et OSName remontés par l'hôte
```

D'autres commandes sont décrites dans [docs/racadm.fr.md](docs/racadm.fr.md).

## Ce que l'iSM apporte

- **Informations du système dans l'iDRAC.** `HostName` reprend le nom réel de l'hôte et `OSName` le `PRETTY_NAME` de `/etc/os-release`, soit « Debian GNU/Linux 13 (trixie) ». Une saisie manuelle dans l'iDRAC est remplacée.
- **Recopie du journal Lifecycle de l'iDRAC dans le journal du système** (`LCLReplication`). Elle n'était pas activée par défaut sur deux des trois iDRAC.
- **Réinitialisation de l'iDRAC depuis l'hôte, corrélation d'événements, collecte SupportAssist** (`dcism-osc`).
- **Chien de garde matériel**, optionnel. Voir [Points d'attention](#points-dattention).

## Points d'attention

- **OpenSSL 1.1 n'est plus maintenu.** Il ne sert qu'aux programmes de l'iSM, qui ne parlent qu'à l'iDRAC par la liaison interne. Le reste du système garde OpenSSL 3.
- **Chien de garde.** L'iSM peut activer `iDRAC.ServiceModule.WatchdogState`. Sur nos trois iDRAC, l'action de reprise est `None` : vérifiez-le avec `racadm getsysinfo -w`. Sinon, l'iDRAC peut redémarrer l'hyperviseur si l'iSM cesse de répondre.
- **Réseau Proxmox.**
  - L'interface `idrac` est créée par l'iSM, et `/etc/network/interfaces` n'est pas modifié.
  - L'interface web de Proxmox peut y ajouter `iface idrac inet manual` lors d'un enregistrement du réseau. C'est sans effet.
  - Le réseau `169.254.0.0/16` reste interne à chaque serveur, même si tous les nœuds utilisent les mêmes adresses.
- **OMSA est inutile et déconseillé.** Il installe Java et Tomcat, ouvre le port **1311** sur toutes les interfaces et occupe environ 140 Mo de mémoire. Il fait aussi double emploi avec l'iDRAC Enterprise. Sur le nœud A, on l'a retiré avec `apt-get remove "srvadmin-*"`, soit 12 paquets, sans gêner l'iSM. Utilisez `remove` et non `purge`, par prudence pour `/opt/dell/srvadmin/iSM`.
- **Paquet Ubuntu 24 (alternative possible, non essayée ici).** `dcism_5.4.0.0-3646.ubuntu24_amd64.deb` (SHA-256 `297b3217…381c7a09`) est lié à **OpenSSL 3** (`libssl.so.3`, `libcrypto.so.3`) et à `libcurl-gnutls.so.4`, tous présents sur Proxmox 9. Il n'aurait donc **pas besoin de `libssl1.1`**. Il dépend de `libcurl4t64`, absent de Debian 12 : il ne peut donc pas servir sous Proxmox 8. Sous Proxmox 9, les retours du forum sont partagés : il fonctionne chez certains et pose des problèmes de démarrage chez d'autres. C'est pourquoi on utilise ici la version Debian 11, éprouvée depuis 21 mois. À noter : le `dcism-osc` 7.4.0.0 livré avec le lot Ubuntu 24 est un fichier différent de celui utilisé ici (SHA-256 `713a0a90…b87a6`, 9,3 Mo contre 8,7 Mo).
- **Mises à jour.** Les paquets installés localement ne sont ni mis à jour ni retirés par `apt`. Ils ont survécu à la mise à niveau 8 → 9. À revérifier lors du passage à Proxmox 10.

## Désinstallation

```bash
./scripts/uninstall-ism.sh
```

## Contenu du dépôt

```
.
├── README.md / README.fr.md                 ce document (anglais / français)
├── LICENSE                                  MIT (scripts et documentation)
├── .github/ISSUE_TEMPLATE/report.md         modèle de signalement bilingue
├── packages/
│   ├── README.md / README.fr.md             origine et licences des paquets
│   ├── SHA256SUMS
│   ├── libssl1.1_1.1.1w-0+deb11u1_amd64.deb
│   ├── dcism-osc_7.4.0.0_amd64.deb          (non publié : à télécharger chez Dell)
│   └── dcism_5.4.0.0-3646.debian11_amd64.deb (non publié : à télécharger chez Dell)
├── scripts/
│   ├── install-ism.sh
│   ├── check-ism.sh
│   ├── uninstall-ism.sh
│   └── collect-diagnostics.sh
└── docs/
    ├── troubleshooting.md / depannage.md
    ├── messages.md / messages.fr.md
    ├── how-it-works.md / fonctionnement.md
    ├── faq.md / faq.fr.md
    ├── alternative-ubuntu24.md / alternative-ubuntu24.fr.md
    └── racadm.md / racadm.fr.md
```

## Sources

- Forum Proxmox, iSM sur PVE 8 (Debian 12) avec un T330 en iDRAC 8 : https://forum.proxmox.com/threads/pve-8-debian-12-kernel-6-dell-t330-idrac-8-idrac-service-module-ism.152591/
- Forum Proxmox, PVE 9 et iSM (dcism) : https://forum.proxmox.com/threads/pve-9-and-idrac-service-module-dcism.182131/
- Forum Proxmox, outils iDRAC pour PVE 8.4 / Debian 12 : https://forum.proxmox.com/threads/hint-dell-idrac-tools-for-pve-8-4-debian-12.167358/
- Dell, configurer et dépanner l'iSM : https://www.dell.com/support/kbdoc/en-in/000188051/how-to-configure-and-troubleshoot-the-idrac-service-module?lang=en

Les paquets Dell restent soumis à la licence de Dell, et `libssl1.1` à celle d'OpenSSL. Ce dépôt n'est ni affilié à Dell ni à Proxmox Server Solutions.
