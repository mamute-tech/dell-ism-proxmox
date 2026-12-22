# Messages de l'iSM rencontrés

[English](messages.md) | **Français**

Tous les messages que l'iSM a écrits dans le journal de systemd sur trois nœuds (`journalctl -u dcismeng -o cat`), de mars 2025 à décembre 2026. Le nombre est le total sur les trois nœuds. Les messages sont donnés tels quels, en anglais, pour pouvoir les rechercher.

| Code | Nombre | Message | Signification / que faire |
|---|---|---|---|
| `ISM0000` | 33 | The iDRAC Service Module is started on the operating system (OS) of server. | Service démarré. Normal. |
| `ISM0002` | 4 | The OS to iDRAC Pass-through is disabled. The iDRAC Service Module is currently enabling the OS to iDRAC Pass-through in the USB NIC mode. | L'iSM active `iDRAC.OS-BMC.AdminState`. Normal au premier démarrage. S'il n'est **pas** suivi de `ISM0047` dans les 2 minutes environ, voir le [dépannage](depannage.md#-limited-functionality-mode---pas-de-connexion-à-lidrac). |
| `ISM0047` | 30 | The iDRAC Service Module (iSM) successfully connected with iDRAC using IPv4 protocol. *(ou …IPv6 protocol.)* | Connecté à l'iDRAC. IPv4 comme IPv6 conviennent. |
| `ISM0004` | 30 | The iDRAC Service Module has successfully started communication with iDRAC. | **Le message à chercher** : tout fonctionne. |
| `ISM0013` | 2 | The feature Lifecycle Log Replication is enabled. | `LCLReplication` vient d'être activé sur l'iDRAC. Normal. |
| `ISM0006` | 14 | The iDRAC Service Module is unable to communicate with iDRAC using the OS to iDRAC Pass-through channel. | La liaison USB ne répond pas. Se répète toutes les quelques minutes. Voir plus bas. |
| `ISM0057` | 3 | The iDRAC Service Module is running with Limited Functionality Mode hence some features are unavailable. Possible reasons are: 1) OS-to-BMC Passthrough setting in iDRAC is disabled 2) USBNIC interface on the host OS does not have a configured IP address. | L'iSM tourne mais n'est pas connecté à l'iDRAC. Voir plus bas. |
| `ISM0010` | 7 | The iDRAC Service Module received a request from the server operating system (OS) to stop the services of Service Module. | Arrêt du service (extinction, `systemctl stop/restart`). Normal. |
| `ISM0012` | 8 | The iDRAC Service Module is successfully ended on the server operating system (OS). | Service arrêté proprement. Normal. |

## Enchaînements

**Démarrage normal** (4 à 6 s) :

```
ISM0000  démarré
ISM0047  connecté (IPv4 ou IPv6)
ISM0004  communication établie
```

**Premier démarrage après installation :**

```
ISM0000  démarré
ISM0002  activation de la liaison
ISM0047  connecté        (environ 1 min plus tard)
ISM0004  communication établie
```

**Problème :**

```
ISM0000  démarré
ISM0002  activation de la liaison
ISM0057  Limited Functionality Mode
ISM0006  unable to communicate …     (se répète)
```

Que faire, dans cet ordre :
1. Vérifier que l'hôte a une interface `idrac` : `ip -br addr show idrac`.
2. `ping 169.254.0.1`. Une entrée ARP bloquée sur `INCOMPLETE` veut dire que l'iDRAC ne répond pas.
3. Sur l'iDRAC, `racadm get iDRAC.OS-BMC` doit afficher `AdminState=Enabled`.
4. Réinitialiser côté iDRAC : `racadm set iDRAC.OS-BMC.AdminState Disabled`, attendre environ 15 s, puis `racadm set iDRAC.OS-BMC.AdminState Enabled`. Ensuite, sur l'hôte, `systemctl restart dcismeng`.
5. Vu une fois de façon isolée : le démarrage suivant a tout remis en ordre.

**Bibliothèque manquante : aucun message `ISM`.** On voit seulement :

```
systemd[1]: Starting dcismeng.service - iDRAC Service Module...
systemd[1]: dcismeng.service: Deactivated successfully.
systemd[1]: Started dcismeng.service - iDRAC Service Module.
```

Le démon ne peut pas charger `libcrypto.so.1.1` et s'arrête avant d'avoir pu écrire quoi que ce soit. Voir le [dépannage](depannage.md).
