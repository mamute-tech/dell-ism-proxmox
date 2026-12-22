# Alternative: the Ubuntu 24 build (no OpenSSL 1.1)

**English** | [Français](alternative-ubuntu24.fr.md)

> **Untested on our nodes.** This page gathers what is known so you can try it carefully. Forum reports on Proxmox 9 are mixed: it works for some users, and others report boot problems.

## Why consider it

| | Debian 11 build (used here) | Ubuntu 24 build |
|---|---|---|
| File | `dcism_5.4.0.0-3646.debian11_amd64.deb` | `dcism_5.4.0.0-3646.ubuntu24_amd64.deb` |
| SHA-256 | `c7c51915…6b253a263` | `297b3217ef0e7372262d1592d0720f1d13825bcbbfa537bba4482307381c7a09` |
| Size (.deb / installed) | 3.6 MB / 24 MB | 1.5 MB / 8.7 MB |
| `Depends` | `libcurl4, usbutils, dcism-osc` | `libcurl4t64, usbutils, dcism-osc` |
| OpenSSL | **1.1** (`libssl.so.1.1`, `libcrypto.so.1.1`) → needs `libssl1.1` from Debian 11 | **3** (`libssl.so.3`, `libcrypto.so.3`), already on Proxmox 9 |
| curl | `libcurl.so.4` (OpenSSL flavour) | `libcurl-gnutls.so.4` (`libcurl3t64-gnutls`, present on Proxmox 9) |
| Proxmox 8 / Debian 12 | works (with `libssl1.1`) | **cannot be installed** (`libcurl4t64` does not exist) |
| Proxmox 9 / Debian 13 | works, proven on 3 nodes | dependencies met, behaviour unverified |

The `dcism-osc` 7.4.0.0 shipped with the Ubuntu 24 bundle is **a different file** from the one used here, even though the version is the same:

| `dcism-osc_7.4.0.0_amd64.deb` | Size | SHA-256 |
|---|---|---|
| shipped with the Debian 11 build (used) | 8,685,100 bytes | `9138b1d8d40b718768d8c09ca6e46fb28392c64d416ddec210842a42555846e5` |
| shipped with the Ubuntu 24 build | 9,279,320 bytes | `713a0a9071ca0a28ebcf6ada780fa5cec3ddebd336b3c6fa7be4c39bac7b87a6` |

## Inspect it without installing

```bash
T=$(mktemp -d)
dpkg-deb -f dcism_5.4.0.0-3646.ubuntu24_amd64.deb Version Depends Installed-Size
dpkg-deb -x dcism_5.4.0.0-3646.ubuntu24_amd64.deb "$T"
objdump -p "$T/opt/dell/srvadmin/iSM/sbin/dsm_ism_srvmgrd" | grep NEEDED
ldd "$T/opt/dell/srvadmin/iSM/sbin/dsm_ism_srvmgrd" | grep "not found"   # nothing expected on Proxmox 9
rm -rf "$T"
```

## Trying it carefully (suggested procedure, untested)

On **one** node, preferably not the one running your router or DNS, with console access through the iDRAC virtual console in case of trouble:

```bash
# 0. back up, and check the iDRAC virtual console works
# 1. remove the Debian 11 build (if installed)
systemctl stop dcismeng
apt-get remove -y dcism dcism-osc
# 2. install the Ubuntu 24 build with its own dcism-osc
apt-get install -y ./dcism-osc_7.4.0.0_amd64.deb ./dcism_5.4.0.0-3646.ubuntu24_amd64.deb
systemctl enable --now dcismeng
journalctl -u dcismeng -f            # expect ISM0047 then ISM0004
# 3. reboot and check that the node boots normally and that iSM reconnects
```

**Rollback:** `apt-get remove -y dcism dcism-osc`, then reinstall the Debian 11 build (`./scripts/install-ism.sh`).

If the node no longer boots normally after this, which is the problem reported on the forums, boot from the iDRAC virtual console into recovery mode and remove the packages.

If you try it, please report the result (works or not, Proxmox version, kernel, server, iDRAC) in an issue.
