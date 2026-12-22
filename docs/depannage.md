# Dépannage

[English](troubleshooting.md) | **Français**

## Le service ne démarre pas : `libcrypto.so.1.1` introuvable

```
/opt/dell/srvadmin/iSM/bin/Invoke-iSMPKIHelper: error while loading shared libraries: libcrypto.so.1.1: cannot open shared object file: No such file or directory
/var/lib/dpkg/info/dcism.postinst: line 185: [: -eq: unary operator expected
```

L'iSM 5.4.0 est lié à OpenSSL 1.1, absent de Debian 13. `apt` annonce pourtant une installation réussie et `dcismeng` reste `inactive`.

Remède : installer `libssl1.1` (Debian 11), puis relancer la configuration de l'iSM :

```bash
apt-get install -y ./packages/libssl1.1_1.1.1w-0+deb11u1_amd64.deb
apt-get install -y --reinstall ./packages/dcism_5.4.0.0-3646.debian11_amd64.deb
systemctl start dcismeng
```

`./scripts/install-ism.sh` installe dans le bon ordre et gère ce cas.

Autre forme du même problème, au démarrage du serveur : le service démarre puis s'arrête aussitôt, sans message de l'iSM :

```
systemd[1]: Starting dcismeng.service - iDRAC Service Module...
systemd[1]: dcismeng.service: Deactivated successfully.
systemd[1]: Started dcismeng.service - iDRAC Service Module.
```

Vu sous Proxmox 8 (Debian 12) : OpenSSL 1.1 y manque aussi. Contrôle : `ldd /opt/dell/srvadmin/iSM/bin/Invoke-iSMPKIHelper | grep "not found"`.

## « Limited Functionality Mode » : pas de connexion à l'iDRAC

Vu sur un serveur où une ancienne version de l'iSM (4.1) avait été installée autrefois.

Symptômes :

- le journal reste bloqué sur `The iDRAC Service Module is currently enabling the OS to iDRAC Pass-through in the USB NIC mode.`, puis affiche `The iDRAC Service Module is running with Limited Functionality Mode hence some features are unavailable.` ;
- `ping 169.254.0.1` échoue, `ip neigh show dev idrac` donne `169.254.0.1 INCOMPLETE` ;
- sur l'iDRAC, `racadm get iDRAC.ServiceModule` affiche `ServiceModuleState=Not Running` et l'ancienne version.

Remède : réinitialiser la liaison côté iDRAC, puis redémarrer l'iSM.

```
racadm set iDRAC.OS-BMC.AdminState Disabled      # sur l'iDRAC ; attendre ~15 s
racadm set iDRAC.OS-BMC.AdminState Enabled
systemctl restart dcismeng                       # sur l'hôte ; attendre ~1 min
```

L'iSM s'est alors connecté en IPv6 (adresse de lien local) :

```
The iDRAC Service Module (iSM) successfully connected with iDRAC using IPv6 protocol.
The iDRAC Service Module has successfully started communication with iDRAC.
```

L'interface `idrac` n'a plus d'adresse IPv4 ensuite, ce qui ne gêne pas.

### Incident ponctuel

Sur un nœud en service depuis des mois, un seul démarrage (sur 29) a donné en boucle :

```
ISM0006  The iDRAC Service Module is unable to communicate with iDRAC using the OS to iDRAC Pass-through channel.
ISM0057  The iDRAC Service Module is running with Limited Functionality Mode hence some features are unavailable.
```

Revenu à la normale au démarrage suivant sans intervention. Si cela persiste : `systemctl restart dcismeng`, puis la réinitialisation `OS-BMC` ci-dessus.

## Le journal Lifecycle n'arrive pas dans le journal du système

`LCLReplication` peut rester désactivé selon l'historique de l'iDRAC :

```
racadm get iDRAC.ServiceModule.LCLReplication
racadm set iDRAC.ServiceModule.LCLReplication Enabled
```

## Le nom ou le système affiché par l'iDRAC est faux

Avec l'iSM, `System.ServerOS` est écrit par l'hôte : `HostName` = nom réel de l'hôte (`hostname -f`), `OSName` = `PRETTY_NAME` de `/etc/os-release` (« Debian GNU/Linux 13 (trixie) »). Une valeur saisie à la main dans l'iDRAC est remplacée. Pour changer ce qui s'affiche, changer le nom de l'hôte.

## Pare-feu de Proxmox

Testé avec le pare-feu de Proxmox activé au niveau du centre de données (politique entrante `DROP`) : l'iSM s'est connecté sans règle supplémentaire.

## Chien de garde (watchdog)

L'iSM peut activer `iDRAC.ServiceModule.WatchdogState`. Si l'action de reprise n'est pas `None`, l'iDRAC peut redémarrer ou éteindre l'hyperviseur quand l'iSM cesse de répondre (arrêt du service, mise à jour…).

```
racadm getsysinfo -w                                         # Recovery Action = None attendu
racadm set iDRAC.ServiceModule.WatchdogState Disabled        # pour le couper
```

## Paquet Ubuntu 24

`dcism_5.4.0.0-3646.ubuntu24_amd64.deb` est lié à OpenSSL 3 et n'aurait pas besoin de `libssl1.1`, mais il n'est pas essayé ici et les retours sous Proxmox 9 sont partagés, avec des problèmes de démarrage chez certains. Voir le README.
