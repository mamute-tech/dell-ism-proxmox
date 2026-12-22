# Commandes iDRAC utiles (racadm)

[English](racadm.md) | **Français**

À lancer en SSH sur l'iDRAC.

## État de l'iSM

```
racadm get iDRAC.ServiceModule
```

| Clé | Valeur attendue |
|---|---|
| `ServiceModuleState` | `Running` |
| `ServiceModuleVersion` | `5.4.0.0` |
| `OSInfo` | `Enabled` |
| `LCLReplication` | `Enabled` (recopie du journal Lifecycle vers l'hôte) |
| `WatchdogState` | au choix ; vérifier `WatchdogRecoveryAction=None` |

## Liaison interne hôte ↔ iDRAC

```
racadm get iDRAC.OS-BMC
```

| Clé | Valeur attendue |
|---|---|
| `AdminState` | `Enabled` (l'iSM l'active lui-même) |
| `PTMode` | `usb-p2p` |
| `UsbNicIpAddress` | `169.254.0.1` (l'hôte prend `169.254.0.2`) |

## Informations du système remontées

```
racadm get System.ServerOS
racadm getsysinfo
```

## Journal Lifecycle

```
racadm lclog view -n 20
```

## Version et modèle

```
racadm getversion
racadm getsysinfo -s
```

## Connexion SSH par clé

L'iDRAC 8 accepte les clés **RSA 2048 ou 4096** (pas ed25519 ni ECDSA ; RSA 8192 refusé). Fonction de la licence Enterprise.

```
racadm sshpkauth -i 2 -k 1 -t "ssh-rsa AAAA... commentaire"   # utilisateur 2, emplacement 1
racadm sshpkauth -i 2 -k all -v                               # contrôle
```
