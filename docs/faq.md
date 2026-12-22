# FAQ

**English** | [Français](faq.fr.md)

### Does it work on Proxmox VE 8 (Debian 12)?

Yes. Node A ran it on Proxmox 8.3.x (Debian 12) from March 2025 to December 2026, with **the same method**: the Debian 11 build plus `libssl1.1`. Debian 12 ships OpenSSL 3 only, so `libssl1.1` is needed there too. The Ubuntu 24 build cannot be installed on Debian 12, because it requires `libcurl4t64`.

### What happens when upgrading Proxmox 8 → 9?

Nothing special. Node A went from 8.3.5 → 8.4.21 → 9.3.1 (Debian 12 → 13) on 2026-12-14. iSM kept working with no reinstall and no change: every boot since then has connected. The `libssl1.1` package stays installed through the upgrade. If it gets removed for any reason, iSM stops (`Deactivated successfully`); just reinstall it.

### Which servers and iDRAC versions?

Tested on **iDRAC 8** only (13th-generation PowerEdge: R230, R730, firmware 2.86.86.86).
- **iDRAC 7** (12th generation) and **iDRAC 9** (14th generation and later): not tested here. iSM 5.4.0 is the same software for these generations according to Dell, so the method should apply. Check that Dell lists your model for iSM 5.4.
- Dell's iSM troubleshooting article lists the R730/R730xd among its models, alongside iDRAC 7, 8 and 9 platforms.

### Which iDRAC license?

Tested with **Enterprise**. Dell documents iSM as working with Express too. Some features, such as SupportAssist collection and certain remote actions, depend on the license level.

### Do I need OMSA (OpenManage Server Administrator)?

No. iSM works on its own. OMSA adds a Java/Tomcat web server on port 1311 and uses about 140 MB of RAM. On a server with an Enterprise iDRAC, it is redundant. On node A it was removed (`apt-get remove "srvadmin-*"`) without affecting iSM.

### Does iSM interfere with the Proxmox network or firewall?

- **Network.** It creates an `idrac` interface (`169.254.0.2/16` or IPv6 link-local) and does not modify `/etc/network/interfaces`. The Proxmox web UI may list that interface and add `iface idrac inet manual` when you save the network config; this is harmless.
- **Firewall.** iSM worked with the Proxmox firewall enabled (datacenter inbound policy `DROP`), with no extra rule. It does not change the firewall (`firewall_enabled=false`).

### Does it work in a Proxmox cluster?

Each node talks only to its own iDRAC over its internal USB link, so the cluster changes nothing. The three nodes tested here were standalone, but every node uses the same `169.254.0.x` addresses without conflict, since the link never leaves the server.

### Is OpenSSL 1.1 a security risk?

OpenSSL 1.1 has been end-of-life since September 2023. Here it is used only by the iSM binaries, which talk only to the local iDRAC over the internal USB link (`169.254.0.1:443`). The rest of the system, Proxmox included, keeps using OpenSSL 3. To get rid of it, see the [Ubuntu 24 build](alternative-ubuntu24.md), which is linked against OpenSSL 3 but untested here.

### Will an iDRAC value typed by hand (OS name, hostname) be kept?

No. iSM writes `System.ServerOS` itself:
- `HostName` from the host's name;
- `OSName` from `PRETTY_NAME` in `/etc/os-release` ("Debian GNU/Linux 13 (trixie)", not "Proxmox").

### Can iSM reboot my hypervisor by itself?

Only if the **watchdog** is enabled **and** its recovery action is something other than `None`. Check with `racadm getsysinfo -w` (expect `Recovery Action = None`), or turn it off: `racadm set iDRAC.ServiceModule.WatchdogState Disabled`.

### The iDRAC still shows an old iSM version

That is a leftover from an old install, seen with 4.1.0.0. It goes away once the new iSM connects. If it never does, see [troubleshooting](troubleshooting.md#limited-functionality-mode-no-connection-to-the-idrac).

### Where do I get the Dell packages?

From Dell's support site, on the "Drivers & Downloads" page for your server: iDRAC Service Module 5.4.0 for Debian 11. Check them against [packages/SHA256SUMS](../packages/SHA256SUMS). The Debian 11 build is a 3.6 MB `.deb`. In our case, the files had stayed in `/var/cache/apt/archives/` on the first node since 2024. They are not included in this repository because of Dell's license. **If they disappear from Dell's site, open an issue.**

### How do I report a problem?

Run `./scripts/collect-diagnostics.sh` and attach the output to an issue. The script masks the hostname, MAC addresses and serial numbers. See [.github/ISSUE_TEMPLATE](../.github/ISSUE_TEMPLATE/).
