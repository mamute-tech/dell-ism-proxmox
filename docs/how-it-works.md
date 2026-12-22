# How iSM works on Proxmox

**English** | [Français](fonctionnement.md)

Notes taken from a working install (iSM 5.4.0.0-3646.debian11, Proxmox VE 9.3.1). Use them to see where things can break.

## Overview

```
  Proxmox host                                       iDRAC 8
  ┌──────────────────────────────┐                   ┌──────────────────────┐
  │ dcismeng.service             │                   │                      │
  │  └ dsm_ism_srvmgrd ──────────┼── idrac (USB NIC) ┼─ 169.254.0.1         │
  │       169.254.0.2/16         │   usb-p2p         │  OS-BMC AdminState   │
  │       (or IPv6 link-local)   │                   │  = Enabled           │
  └──────────────────────────────┘                   └──────────────────────┘
```

1. The iDRAC exposes a **virtual USB network card** to the host: USB `413c:a102`, "Dell Computer Corp. iDRAC Virtual NIC", behind hub `413c:a001`. It only appears once `iDRAC.OS-BMC.AdminState` is `Enabled`.
2. A udev rule starts `dcismeng.service` when that device appears.
3. If the pass-through is off, iSM turns it on (message `ISM0002`). The host gets `169.254.0.2/16` on an interface named `idrac`, and the iDRAC answers on `169.254.0.1`.
4. iSM talks to the iDRAC over that link, using IPv4 (`ISM0047 … IPv4 protocol`) or IPv6 link-local (`ISM0047 … IPv6 protocol`). Then `ISM0004` reports that communication has started.
5. This link is a point-to-point USB connection inside each server. Every node uses the same `169.254.0.x` addresses without conflict, and nothing goes out on the physical network.

## Timings measured

| Situation | From `ISM0000` (start) to `ISM0004` (connected) |
|---|---|
| Normal boot (node A, node C) | **4 to 6 s** |
| First start after install, when the pass-through had to be enabled | about **1 min 10 s** |
| Proxmox boot (`systemd-analyze`) | 50 to 60 s in total |

## Packages and files

### `dcism` (5.4.0.0-3646.debian11, about 24 MB)

| Path | Role |
|---|---|
| `/lib/systemd/system/dcismeng.service` | service unit (see below) |
| `/lib/udev/rules.d/95-iSM-usbnic-deb-systemd.rules` | starts the service when the USB NIC appears |
| `/opt/dell/srvadmin/iSM/sbin/dsm_ism_srvmgrd` | main daemon (about 18 MB RSS) |
| `/opt/dell/srvadmin/iSM/sbin/dcism-setup_usbintf.sh` | sets up the `idrac` interface |
| `/opt/dell/srvadmin/iSM/bin/ism-get-package.sh` | `ExecStartPre`: loads `ipmi_devintf`, records the install date |
| `/opt/dell/srvadmin/iSM/bin/Invoke-iSMPKIHelper` | certificate helper; **the first binary to fail without OpenSSL 1.1** |
| `/opt/dell/srvadmin/iSM/bin/Invoke-iDRACHardReset`, `Invoke-FullPowerCycle`, `Invoke-SupportAssistCollection`, `Invoke-iDRACLauncher` | actions available from the host |
| `/opt/dell/srvadmin/iSM/bin/dcismcfg`, `dchosmicli` | configuration tools |
| `/opt/dell/srvadmin/iSM/lib64/dcism/ismmutlogger` | logger; also fails without OpenSSL 1.1 |
| `/opt/dell/srvadmin/iSM/etc/ini/*.ini` | per-feature settings |
| `/opt/dell/srvadmin/iSM/etc/ini/dcos2idrac.ini` | "OS to iDRAC" settings: `connect_address=169.254.0.1`, `connect_port=443`, `firewall_enabled=false` |
| `/opt/dell/srvadmin/iSM/etc/ini/software-package.ini` | install date |
| `/opt/dell/srvadmin/iSM/etc/ini/usbnicconfig.ini` | created by udev when the USB NIC appears |
| `/var/log/dcism64.log` | iSM log settings (`loglevel=4`, `logtarget=5`) |

The useful messages go to the **systemd journal**: `journalctl -u dcismeng`.

### `dcism-osc` (7.4.0.0)

`/opt/dell/srvadmin/iSM/OSCollector/`: the OS collector for SupportAssist (`collector`, `LinuxAdvanceLog.sh`, `dell-sysreport-bsd.sh`, `7z`). `dcism` requires it.

### Service unit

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

The `-` prefixes mean **systemd ignores failures**. That is why a missing library only shows up as `Deactivated successfully` and not as an error.

### udev rule

```
SUBSYSTEM=="usb", ATTR{idVendor}=="413c", ATTR{idProduct}=="a102", ATTR{manufacturer}=="Dell(TM)", ACTION=="add", RUN+="/usr/bin/touch /opt/dell/srvadmin/iSM/etc/ini/usbnicconfig.ini"
SUBSYSTEM=="usb", ATTR{idVendor}=="413c", ATTR{idProduct}=="a102", ATTR{manufacturer}=="Dell(TM)", ACTION=="add", PROGRAM="/bin/systemctl is-enabled dcismeng.service", RESULT=="enabled", TAG+="systemd", ENV{SYSTEMD_WANTS}+="dcismeng.service", RUN+="/bin/systemctl --no-block start dcismeng.service"
```

## Libraries

The binaries are linked as follows (`objdump -p … | grep NEEDED`):

| Binary | Debian 11 build (used) | Ubuntu 24 build |
|---|---|---|
| `Invoke-iSMPKIHelper` | `libcrypto.so.1.1` | `libcrypto.so.3` |
| `dsm_ism_srvmgrd` | `libcurl.so.4`, `libssl.so.1.1`, `libcrypto.so.1.1` | `libcurl-gnutls.so.4`, `libssl.so.3`, `libcrypto.so.3` |

On Proxmox 9:
- `libssl.so.3`, `libcrypto.so.3` and `libcurl-gnutls.so.4` (`libcurl3t64-gnutls` 8.14.1) are present;
- `libssl.so.1.1` and `libcrypto.so.1.1` are **not**, which is why Debian 11's `libssl1.1` is installed.

To check what is missing on your system:

```bash
for b in /opt/dell/srvadmin/iSM/bin/Invoke-iSMPKIHelper /opt/dell/srvadmin/iSM/sbin/dsm_ism_srvmgrd; do
  echo "$b"; ldd "$b" | grep "not found"
done
```

## IPv4 address on the `idrac` interface

The `AddIpToInterface` function in `dcism-setup_usbintf.sh` only uses `/sbin/ifconfig`, from the `net-tools` package. **`net-tools` was not installed on any of the three nodes.** Even so:
- nodes A and C did get `169.254.0.2/16`, and iSM connected over **IPv4**;
- node B, after resetting the pass-through, had **no IPv4 address**, and iSM connected over **IPv6** link-local. That works just as well.

The IPv4 address is therefore set some other way, probably by the daemon itself. If your iSM stays in "Limited Functionality Mode" with an `idrac` interface that has no address and no IPv6, installing `net-tools` (`apt-get install net-tools`) is worth a try. That is an **untested hypothesis**.

## Processes and ports

- One process: `dsm_ism_srvmgrd`, about 18 MB of RAM.
- **No listening port** on the host's physical network.
- `dcos2idrac.ini` has `firewall_enabled=false`: iSM does not touch the host firewall.
