# Useful iDRAC commands (racadm)

**English** | [Français](racadm.fr.md)

Run these over SSH on the iDRAC.

## iSM status

```
racadm get iDRAC.ServiceModule
```

| Key | Expected value |
|---|---|
| `ServiceModuleState` | `Running` |
| `ServiceModuleVersion` | `5.4.0.0` |
| `OSInfo` | `Enabled` |
| `LCLReplication` | `Enabled` (Lifecycle log copied to the host) |
| `WatchdogState` | your choice; check `WatchdogRecoveryAction=None` |

## Host ↔ iDRAC pass-through

```
racadm get iDRAC.OS-BMC
```

| Key | Expected value |
|---|---|
| `AdminState` | `Enabled` (iSM enables it by itself) |
| `PTMode` | `usb-p2p` |
| `UsbNicIpAddress` | `169.254.0.1` (the host takes `169.254.0.2`) |

## OS information reported

```
racadm get System.ServerOS
racadm getsysinfo
```

## Lifecycle log

```
racadm lclog view -n 20
```

## Version and model

```
racadm getversion
racadm getsysinfo -s
```

## SSH key login

iDRAC 8 accepts **RSA 2048 or 4096** keys. ed25519 and ECDSA are not supported, and RSA 8192 is refused. Key login is an Enterprise license feature.

```
racadm sshpkauth -i 2 -k 1 -t "ssh-rsa AAAA... comment"   # user 2, slot 1
racadm sshpkauth -i 2 -k all -v                           # check
```
