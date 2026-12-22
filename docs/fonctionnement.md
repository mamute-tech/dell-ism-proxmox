# Fonctionnement de l'iSM sur Proxmox

[English](how-it-works.md) | **Français**

Observations faites sur une installation qui fonctionne (iSM 5.4.0.0-3646.debian11, Proxmox VE 9.3.1). Elles servent à comprendre où les choses peuvent casser.

## Vue d'ensemble

```
  Hôte Proxmox                                       iDRAC 8
  ┌──────────────────────────────┐                   ┌──────────────────────┐
  │ dcismeng.service             │                   │                      │
  │  └ dsm_ism_srvmgrd ──────────┼── idrac (USB NIC) ┼─ 169.254.0.1         │
  │       169.254.0.2/16         │   usb-p2p         │  OS-BMC AdminState   │
  │       (ou IPv6 lien local)   │                   │  = Enabled           │
  └──────────────────────────────┘                   └──────────────────────┘
```

1. L'iDRAC présente à l'hôte une **carte réseau USB virtuelle** : USB `413c:a102`, « Dell Computer Corp. iDRAC Virtual NIC », derrière le concentrateur `413c:a001`. Elle n'apparaît que si `iDRAC.OS-BMC.AdminState` vaut `Enabled`.
2. Une règle udev lance `dcismeng.service` quand ce périphérique apparaît.
3. Si la liaison est coupée, l'iSM l'active (message `ISM0002`). L'hôte prend `169.254.0.2/16` sur une interface nommée `idrac`, et l'iDRAC répond sur `169.254.0.1`.
4. L'iSM dialogue avec l'iDRAC par cette liaison, en IPv4 (`ISM0047 … IPv4 protocol`) ou en IPv6 lien local (`ISM0047 … IPv6 protocol`). Puis `ISM0004` signale que la communication est établie.
5. Cette liaison est une connexion USB point à point, interne à chaque serveur. Tous les nœuds utilisent les mêmes adresses `169.254.0.x` sans conflit, et rien ne sort sur le réseau physique.

## Durées mesurées

| Situation | De `ISM0000` (démarrage) à `ISM0004` (connecté) |
|---|---|
| Démarrage normal (nœuds A et C) | **4 à 6 s** |
| Premier démarrage après installation, quand la liaison a dû être activée | environ **1 min 10 s** |
| Démarrage complet de Proxmox (`systemd-analyze`) | 50 à 60 s |

## Paquets et fichiers

### `dcism` (5.4.0.0-3646.debian11, environ 24 Mo)

| Chemin | Rôle |
|---|---|
| `/lib/systemd/system/dcismeng.service` | unité du service (voir plus bas) |
| `/lib/udev/rules.d/95-iSM-usbnic-deb-systemd.rules` | lance le service quand la carte USB apparaît |
| `/opt/dell/srvadmin/iSM/sbin/dsm_ism_srvmgrd` | démon principal (environ 18 Mo de mémoire) |
| `/opt/dell/srvadmin/iSM/sbin/dcism-setup_usbintf.sh` | configure l'interface `idrac` |
| `/opt/dell/srvadmin/iSM/bin/ism-get-package.sh` | `ExecStartPre` : charge `ipmi_devintf`, note la date d'installation |
| `/opt/dell/srvadmin/iSM/bin/Invoke-iSMPKIHelper` | gestion des certificats ; **premier binaire à échouer sans OpenSSL 1.1** |
| `/opt/dell/srvadmin/iSM/bin/Invoke-iDRACHardReset`, `Invoke-FullPowerCycle`, `Invoke-SupportAssistCollection`, `Invoke-iDRACLauncher` | actions disponibles depuis l'hôte |
| `/opt/dell/srvadmin/iSM/bin/dcismcfg`, `dchosmicli` | outils de configuration |
| `/opt/dell/srvadmin/iSM/lib64/dcism/ismmutlogger` | journalisation ; échoue aussi sans OpenSSL 1.1 |
| `/opt/dell/srvadmin/iSM/etc/ini/*.ini` | réglages de chaque fonction |
| `/opt/dell/srvadmin/iSM/etc/ini/dcos2idrac.ini` | réglages « OS vers iDRAC » : `connect_address=169.254.0.1`, `connect_port=443`, `firewall_enabled=false` |
| `/opt/dell/srvadmin/iSM/etc/ini/software-package.ini` | date d'installation |
| `/opt/dell/srvadmin/iSM/etc/ini/usbnicconfig.ini` | créé par udev quand la carte USB apparaît |
| `/var/log/dcism64.log` | réglages du journal de l'iSM (`loglevel=4`, `logtarget=5`) |

Les messages utiles vont dans le **journal de systemd** : `journalctl -u dcismeng`.

### `dcism-osc` (7.4.0.0)

`/opt/dell/srvadmin/iSM/OSCollector/` : le collecteur du système pour SupportAssist (`collector`, `LinuxAdvanceLog.sh`, `dell-sysreport-bsd.sh`, `7z`). `dcism` en dépend.

### Unité du service

```ini
[Unit]
Description=iDRAC Service Module
After=rsyslog.service
After=network.target
[Service]
Type=forking
ExecStart=-/opt/dell/srvadmin/iSM/sbin/dsm_ism_srvmgrd
ExecStartPre=-/opt/dell/srvadmin/iSM/bin/ism-get-package.sh
[Install]
WantedBy=multi-user.target
```

Les préfixes `-` signifient que **systemd ignore les échecs**. C'est pourquoi une bibliothèque manquante n'apparaît que sous la forme `Deactivated successfully`, et pas comme une erreur.

### Règle udev

```
SUBSYSTEM=="usb", ATTR{idVendor}=="413c", ATTR{idProduct}=="a102", ATTR{manufacturer}=="Dell(TM)", ACTION=="add", RUN+="/usr/bin/touch /opt/dell/srvadmin/iSM/etc/ini/usbnicconfig.ini"
SUBSYSTEM=="usb", ATTR{idVendor}=="413c", ATTR{idProduct}=="a102", ATTR{manufacturer}=="Dell(TM)", ACTION=="add", PROGRAM="/bin/systemctl is-enabled dcismeng.service", RESULT=="enabled", TAG+="systemd", ENV{SYSTEMD_WANTS}+="dcismeng.service", RUN+="/bin/systemctl --no-block start dcismeng.service"
```

## Bibliothèques

Les binaires sont liés comme suit (`objdump -p … | grep NEEDED`) :

| Binaire | Version Debian 11 (utilisée) | Version Ubuntu 24 |
|---|---|---|
| `Invoke-iSMPKIHelper` | `libcrypto.so.1.1` | `libcrypto.so.3` |
| `dsm_ism_srvmgrd` | `libcurl.so.4`, `libssl.so.1.1`, `libcrypto.so.1.1` | `libcurl-gnutls.so.4`, `libssl.so.3`, `libcrypto.so.3` |

Sur Proxmox 9 :
- `libssl.so.3`, `libcrypto.so.3` et `libcurl-gnutls.so.4` (`libcurl3t64-gnutls` 8.14.1) sont présents ;
- `libssl.so.1.1` et `libcrypto.so.1.1` **ne le sont pas**, d'où l'installation de `libssl1.1` de Debian 11.

Pour voir ce qui manque sur votre système :

```bash
for b in /opt/dell/srvadmin/iSM/bin/Invoke-iSMPKIHelper /opt/dell/srvadmin/iSM/sbin/dsm_ism_srvmgrd; do
  echo "$b"; ldd "$b" | grep "not found"
done
```

## Adresse IPv4 de l'interface `idrac`

La fonction `AddIpToInterface` de `dcism-setup_usbintf.sh` n'utilise que `/sbin/ifconfig`, du paquet `net-tools`. **`net-tools` n'était installé sur aucun des trois nœuds.** Pourtant :
- les nœuds A et C ont bien reçu `169.254.0.2/16`, et l'iSM s'est connecté en **IPv4** ;
- le nœud B, après la réinitialisation de la liaison, n'avait **aucune adresse IPv4**, et l'iSM s'est connecté en **IPv6** lien local. Ça fonctionne tout aussi bien.

L'adresse IPv4 est donc posée autrement, probablement par le démon lui-même. Si votre iSM reste en « Limited Functionality Mode » avec une interface `idrac` sans adresse et sans IPv6, installer `net-tools` (`apt-get install net-tools`) vaut la peine d'être essayé. C'est une **hypothèse non vérifiée**.

## Processus et ports

- Un seul processus : `dsm_ism_srvmgrd`, environ 18 Mo de mémoire.
- **Aucun port en écoute** sur le réseau physique de l'hôte.
- `dcos2idrac.ini` contient `firewall_enabled=false` : l'iSM ne touche pas au pare-feu de l'hôte.
