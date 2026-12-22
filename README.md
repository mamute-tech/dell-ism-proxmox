# Dell iDRAC Service Module (iSM) on Proxmox VE 9 (Debian 13)

**English** | [Français](README.fr.md)

Install and run **Dell iDRAC Service Module (iSM) 5.4.0** on **Proxmox VE 9.x** hypervisors (based on Debian 13 "trixie"), an OS Dell does not support.

## TL;DR

- Package used: **iSM 5.4.0 for Debian 11** (`dcism_5.4.0.0-3646.debian11_amd64.deb`), plus its OS collector `dcism-osc` 7.4.0.0.
- The only missing dependency on Debian 12 **and** 13 is **OpenSSL 1.1** (`libcrypto.so.1.1`). Install Debian 11's `libssl1.1` 1.1.1w. It sits alongside OpenSSL 3 without replacing it.
- **OpenManage Server Administrator (OMSA) is not needed.**
- Works on **three nodes**:
  - two R230 and one R730, all iDRAC 8 Enterprise;
  - including reboots;
  - with or without the Proxmox firewall;
  - through a **Proxmox 8 → 9 upgrade** without reinstalling.

## Documentation

| Document | Content |
|---|---|
| [docs/troubleshooting.md](docs/troubleshooting.md) | errors seen, exact messages, fixes |
| [docs/messages.md](docs/messages.md) | every `ISM00xx` message seen, with meaning and normal/problem sequences |
| [docs/how-it-works.md](docs/how-it-works.md) | USB pass-through, files installed, service unit, udev rule, libraries, timings |
| [docs/faq.md](docs/faq.md) | Proxmox 8, 8 → 9 upgrade, other iDRAC generations, license, OMSA, cluster, firewall, OpenSSL 1.1 |
| [docs/alternative-ubuntu24.md](docs/alternative-ubuntu24.md) | the Ubuntu 24 build linked against OpenSSL 3 (untested here), how to try it carefully |
| [docs/racadm.md](docs/racadm.md) | useful iDRAC commands, SSH key login |
| [scripts/collect-diagnostics.sh](scripts/collect-diagnostics.sh) | gathers everything useful for an issue, with hostname, MAC, IP and serials masked |

## Tested hardware and software

### Servers

| Node | Server | BIOS | iDRAC | License | iDRAC firmware | Storage controller |
|---|---|---|---|---|---|---|
| A | Dell PowerEdge **R230** (13th gen, C236 chipset) | 2.20.0 | **iDRAC 8** | Enterprise | 2.86.86.86 | PERC H330 Adapter (25.5.9.0001) |
| B | Dell PowerEdge **R230** | 2.20.0 | **iDRAC 8** | Enterprise | 2.86.86.86 | — |
| C | Dell PowerEdge **R730** | 2.13.0 | **iDRAC 8** | Enterprise | 2.86.86.86 | — |

2.86.86.86 is the latest iDRAC 8 firmware.

On the host, the iDRAC virtual NIC shows up as USB device `413c:a102` ("Dell Computer Corp. iDRAC Virtual NIC"), behind hub `413c:a001`.

### Operating system

| Component | Version |
|---|---|
| Proxmox VE | 9.3.1 (`pve-manager/9.3.1/4cbab754a7da645d`) |
| Debian | 13 "trixie" (`base-files` 13.8+deb13u8) |
| Kernel | 7.0.14-36-pve |
| `libcurl4t64` (provides `libcurl4`) | 8.14.1-2+deb13u7 |
| `usbutils` | 1:018-2 |

### Installed packages

| Package | Version | SHA-256 |
|---|---|---|
| `libssl1.1` | 1.1.1w-0+deb11u1 | `aadf8b4b197335645b230c2839b4517aa444fd2e8f434e5438c48a18857988f7` |
| `dcism-osc` | 7.4.0.0 | `9138b1d8d40b718768d8c09ca6e46fb28392c64d416ddec210842a42555846e5` |
| `dcism` | 5.4.0.0-3646.debian11 | `c7c519155208cd7624f8257eb76a6274902411a2baa85bcd0dfe0606b253a263` |

`dcism` depends on `libcurl4, usbutils, dcism-osc` and takes about 24 MB installed. When running, the `dsm_ism_srvmgrd` service uses about 18 MB of RAM. It opens no network port.

## History and field notes

### Node A: installed on Proxmox 8, kept on Proxmox 9

| Date | Event |
|---|---|
| 2025-02-15 | Proxmox VE 8.3.0 (Debian 12) installed |
| 2025-03-16 18:01 | `dcism` 5.4.0 (Debian 11 build) and `dcism-osc` 7.4.0 installed |
| 2025-03-16 18:07 and 19:02 | The service starts then stops immediately (`dcismeng.service: Deactivated successfully`): **OpenSSL 1.1 missing, already on Debian 12** |
| 2025-03-16 18:53 | OMSA 11.1 (`srvadmin-*`) installed; it does not fix the problem |
| 2025-03-16 19:21 | `libssl1.1` 1.1.1w (Debian 11) installed → iSM works |
| 2025-04-04 | One boot in "Limited Functionality Mode" (`ISM0006`, `ISM0057`); back to normal on the next boot with no action taken |
| 2026-12-14 | Upgrade from Proxmox 8.3.5 → 8.4.21 → **9.3.1** (Debian 12 → 13): **iSM keeps working with no reinstall** |
| 2026-12-22 | OMSA removed (`apt-get remove "srvadmin-*"`); iSM reconnects normally |

Logged boots since installation: **26 successful, 3 without a connection**. Two of those three failures happened on installation day, before OpenSSL 1.1 was added. The third is the one-off incident of April 2025. Every boot since the move to Proxmox 9 has succeeded.

### Node C: fresh install on Proxmox 9

1. Installing `dcism` without `libssl1.1` "succeeds", but with these errors, and the service stays `inactive`:

   ```
   Setting up dcism (5.4.0.0-3646.debian11) ...
   Created symlink '/etc/systemd/system/multi-user.target.wants/dcismeng.service' → '/usr/lib/systemd/system/dcismeng.service'.
   /opt/dell/srvadmin/iSM/bin/Invoke-iSMPKIHelper: error while loading shared libraries: libcrypto.so.1.1: cannot open shared object file: No such file or directory
   /var/lib/dpkg/info/dcism.postinst: line 185: [: -eq: unary operator expected
   /opt/dell/srvadmin/iSM/bin/Invoke-iSMPKIHelper: error while loading shared libraries: libcrypto.so.1.1: cannot open shared object file: No such file or directory
   /var/lib/dpkg/info/dcism.postinst: line 233: [: -eq: unary operator expected
   /opt/dell/srvadmin/iSM/lib64/dcism/ismmutlogger: error while loading shared libraries: libcrypto.so.1.1: cannot open shared object file: No such file or directory
   ```

2. Install `libssl1.1`, then reinstall `dcism` to rerun its configuration. iSM connects in a little over a minute:

   ```
   The iDRAC Service Module is started on the operating system (OS) of server.
   The iDRAC Service Module is currently enabling the OS to iDRAC Pass-through in the USB NIC mode.
   The iDRAC Service Module (iSM) successfully connected with iDRAC using IPv4 protocol.
   The iDRAC Service Module has successfully started communication with iDRAC.
   ```

3. iSM enables the pass-through on the iDRAC side by itself:
   - `iDRAC.OS-BMC.AdminState` goes from `Disabled` to `Enabled`;
   - the mode is `usb-p2p`;
   - the iDRAC takes `169.254.0.1` and the host takes `169.254.0.2/16`, on the `idrac` interface.

4. After a full server reboot, the service starts, connects and is back to `Running` on the iDRAC, with no action needed.

### Node B: leftover from an old iSM 4.1

Using `scripts/install-ism.sh`, the installation completes with no errors at all. But iSM stays in "Limited Functionality Mode":

```
The iDRAC Service Module is running with Limited Functionality Mode hence some features are unavailable. Possible reasons are: 1) OS-to-BMC Passthrough setting in iDRAC is disabled 2) USBNIC interface on the host OS does not have a configured IP address.
```

Symptoms:
- `ping 169.254.0.1` fails, and `ip neigh` shows `169.254.0.1 INCOMPLETE`;
- the iDRAC shows `ServiceModuleState=Not Running` and `ServiceModuleVersion=4.1.0.0`. This is left over from an old, forgotten iSM installation on that server.

The fix is to disable then re-enable the pass-through on the iDRAC, then restart iSM. See [docs/troubleshooting.md](docs/troubleshooting.md). The connection is then established **over IPv6** (link-local address), and the iDRAC shows `Running` with version 5.4.0.0.

This node has the **Proxmox firewall enabled** (datacenter-level inbound policy `DROP`). No rule was needed.

## Installation

### Prerequisites

- A Proxmox VE 9.x node and `root` access.
- iDRAC 8 with an Express or Enterprise license (tested with Enterprise) and recent firmware. Nothing needs to be enabled by hand on the iDRAC.
- The three packages in [packages/](packages/). `libssl1.1` is included (and downloaded from Debian by the script if missing). **The two Dell packages are not included**: download iDRAC Service Module 5.4.0 for Debian 11 from Dell and check it against `packages/SHA256SUMS`, see [packages/README.md](packages/README.md). If they ever disappear from Dell's site, please open an issue.

### With the script

```bash
git clone <this repository> ism-proxmox && cd ism-proxmox
chmod +x scripts/*.sh
./scripts/install-ism.sh
```

The script:
1. checks the checksums;
2. installs OpenSSL 1.1 first;
3. installs or reinstalls iSM;
4. starts the service;
5. waits up to 3 minutes for the connection to the iDRAC.

It exits with code 2 if the connection does not come up. In that case, see [docs/troubleshooting.md](docs/troubleshooting.md).

### By hand

```bash
cd packages
sha256sum -c SHA256SUMS
apt-get install -y ./libssl1.1_1.1.1w-0+deb11u1_amd64.deb                                   # first
apt-get install -y ./dcism-osc_7.4.0.0_amd64.deb ./dcism_5.4.0.0-3646.debian11_amd64.deb
systemctl enable --now dcismeng
```

**Order matters.** If iSM was installed before OpenSSL 1.1, reinstall it: `apt-get install -y --reinstall ./dcism_5.4.0.0-3646.debian11_amd64.deb`, then `systemctl restart dcismeng`.

## Checking

```bash
./scripts/check-ism.sh
```

On the iDRAC, over SSH:

```
racadm get iDRAC.ServiceModule      # ServiceModuleState=Running, ServiceModuleVersion=5.4.0.0
racadm get iDRAC.OS-BMC             # AdminState=Enabled, PTMode=usb-p2p
racadm get System.ServerOS          # HostName and OSName reported by the host
```

More commands are in [docs/racadm.md](docs/racadm.md).

## What iSM provides

- **OS information in the iDRAC.** `HostName` is the host's real name and `OSName` is the `PRETTY_NAME` from `/etc/os-release`, i.e. "Debian GNU/Linux 13 (trixie)". A value typed by hand in the iDRAC gets overwritten.
- **Replication of the iDRAC Lifecycle log into the OS journal** (`LCLReplication`). It was not enabled by default on two of the three iDRACs.
- **iDRAC reset from the host, event correlation, SupportAssist collection** (`dcism-osc`).
- **Hardware watchdog**, optional. See [Caveats](#caveats).

## Caveats

- **OpenSSL 1.1 is end-of-life.** Only the iSM programs use it, and they only talk to the iDRAC over the internal pass-through. The rest of the system keeps using OpenSSL 3.
- **Watchdog.** iSM may enable `iDRAC.ServiceModule.WatchdogState`. On our three iDRACs the recovery action is `None`: check it with `racadm getsysinfo -w`. Otherwise the iDRAC may reboot the hypervisor if iSM stops responding.
- **Proxmox networking.**
  - The `idrac` interface is created by iSM, and `/etc/network/interfaces` is not modified.
  - The Proxmox web UI may add `iface idrac inet manual` when the network config is saved. This is harmless.
  - The `169.254.0.0/16` network stays internal to each server, even though every node uses the same addresses.
- **OMSA is unnecessary and not recommended.** It installs Java and Tomcat, opens port **1311** on every interface and uses about 140 MB of RAM. It also duplicates what an iDRAC Enterprise already does. On node A it was removed with `apt-get remove "srvadmin-*"` (12 packages) without affecting iSM. Use `remove`, not `purge`, to be safe with `/opt/dell/srvadmin/iSM`.
- **Ubuntu 24 package (possible alternative, untested here).** `dcism_5.4.0.0-3646.ubuntu24_amd64.deb` (SHA-256 `297b3217…381c7a09`) is linked against **OpenSSL 3** (`libssl.so.3`, `libcrypto.so.3`) and `libcurl-gnutls.so.4`, all present on Proxmox 9. It would therefore **not need `libssl1.1`**. It depends on `libcurl4t64`, which Debian 12 does not have, so it cannot be used on Proxmox 8. Forum reports on Proxmox 9 are mixed: it works for some users and causes boot problems for others. That is why the Debian 11 build, proven over 21 months, is used here. Note: the `dcism-osc` 7.4.0.0 shipped with the Ubuntu 24 bundle is a different file from the one used here (SHA-256 `713a0a90…b87a6`, 9.3 MB vs 8.7 MB).
- **Updates.** Locally installed packages are neither updated nor removed by `apt`. They survived the 8 → 9 upgrade. Check again when moving to Proxmox 10.

## Uninstalling

```bash
./scripts/uninstall-ism.sh
```

## Repository layout

```
.
├── README.md / README.fr.md                 this document (English / French)
├── LICENSE                                  MIT (scripts and documentation)
├── .github/ISSUE_TEMPLATE/report.md         bilingual test report / problem template
├── packages/
│   ├── README.md / README.fr.md             package origin and licenses
│   ├── SHA256SUMS
│   ├── libssl1.1_1.1.1w-0+deb11u1_amd64.deb
│   ├── dcism-osc_7.4.0.0_amd64.deb          (not published: download from Dell)
│   └── dcism_5.4.0.0-3646.debian11_amd64.deb (not published: download from Dell)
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

- Proxmox forum, iSM on PVE 8 (Debian 12) with a T330 on iDRAC 8: https://forum.proxmox.com/threads/pve-8-debian-12-kernel-6-dell-t330-idrac-8-idrac-service-module-ism.152591/
- Proxmox forum, PVE 9 and iSM (dcism): https://forum.proxmox.com/threads/pve-9-and-idrac-service-module-dcism.182131/
- Proxmox forum, Dell iDRAC tools for PVE 8.4 / Debian 12: https://forum.proxmox.com/threads/hint-dell-idrac-tools-for-pve-8-4-debian-12.167358/
- Dell, How to configure and troubleshoot the iDRAC Service Module: https://www.dell.com/support/kbdoc/en-in/000188051/how-to-configure-and-troubleshoot-the-idrac-service-module?lang=en

The Dell packages remain under Dell's license, and `libssl1.1` under the OpenSSL license. This repository is affiliated with neither Dell nor Proxmox Server Solutions.
