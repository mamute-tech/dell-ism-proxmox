# Troubleshooting

**English** | [Français](depannage.md)

## The service does not start: `libcrypto.so.1.1` not found

```
/opt/dell/srvadmin/iSM/bin/Invoke-iSMPKIHelper: error while loading shared libraries: libcrypto.so.1.1: cannot open shared object file: No such file or directory
/var/lib/dpkg/info/dcism.postinst: line 185: [: -eq: unary operator expected
```

iSM 5.4.0 is linked against OpenSSL 1.1, which Debian 13 does not ship. `apt` still reports a successful install, and `dcismeng` stays `inactive`.

Fix: install `libssl1.1` (Debian 11), then rerun the iSM configuration:

```bash
apt-get install -y ./packages/libssl1.1_1.1.1w-0+deb11u1_amd64.deb
apt-get install -y --reinstall ./packages/dcism_5.4.0.0-3646.debian11_amd64.deb
systemctl start dcismeng
```

`./scripts/install-ism.sh` installs in the right order and handles this case.

Another form of the same problem, at server boot: the service starts and stops immediately, with no iSM message:

```
systemd[1]: Starting dcismeng.service - iDRAC Service Module...
systemd[1]: dcismeng.service: Deactivated successfully.
systemd[1]: Started dcismeng.service - iDRAC Service Module.
```

Seen on Proxmox 8 (Debian 12), which lacks OpenSSL 1.1 too. To check: `ldd /opt/dell/srvadmin/iSM/bin/Invoke-iSMPKIHelper | grep "not found"`.

## "Limited Functionality Mode": no connection to the iDRAC

Seen on a server where an old iSM version (4.1) had been installed in the past.

Symptoms:

- the journal stays stuck on `The iDRAC Service Module is currently enabling the OS to iDRAC Pass-through in the USB NIC mode.`, then shows `The iDRAC Service Module is running with Limited Functionality Mode hence some features are unavailable.`;
- `ping 169.254.0.1` fails, and `ip neigh show dev idrac` shows `169.254.0.1 INCOMPLETE`;
- on the iDRAC, `racadm get iDRAC.ServiceModule` shows `ServiceModuleState=Not Running` and the old version.

Fix: reset the pass-through on the iDRAC side, then restart iSM.

```
racadm set iDRAC.OS-BMC.AdminState Disabled      # on the iDRAC; wait ~15 s
racadm set iDRAC.OS-BMC.AdminState Enabled
systemctl restart dcismeng                       # on the host; wait ~1 min
```

iSM then connected over IPv6 (link-local address):

```
The iDRAC Service Module (iSM) successfully connected with iDRAC using IPv6 protocol.
The iDRAC Service Module has successfully started communication with iDRAC.
```

Afterwards the `idrac` interface has no IPv4 address, which is not a problem.

### One-off incident

On a node that had been running for months, a single boot (out of 29) looped on:

```
ISM0006  The iDRAC Service Module is unable to communicate with iDRAC using the OS to iDRAC Pass-through channel.
ISM0057  The iDRAC Service Module is running with Limited Functionality Mode hence some features are unavailable.
```

It went back to normal on the next boot with no action. If it persists, run `systemctl restart dcismeng`, then the `OS-BMC` reset above.

## The Lifecycle log does not reach the OS journal

`LCLReplication` may stay disabled depending on the iDRAC's history:

```
racadm get iDRAC.ServiceModule.LCLReplication
racadm set iDRAC.ServiceModule.LCLReplication Enabled
```

## The name or OS shown by the iDRAC is wrong

With iSM, the host writes `System.ServerOS`:
- `HostName` is the host's real name (`hostname -f`);
- `OSName` is the `PRETTY_NAME` from `/etc/os-release` ("Debian GNU/Linux 13 (trixie)").

A value typed by hand in the iDRAC gets overwritten. To change what is displayed, change the host's name.

## Proxmox firewall

Tested with the Proxmox firewall enabled at datacenter level (inbound policy `DROP`). iSM connected with no extra rule.

## Watchdog

iSM may enable `iDRAC.ServiceModule.WatchdogState`. If the recovery action is not `None`, the iDRAC may reboot or power off the hypervisor when iSM stops responding, for example when the service is stopped or updated.

```
racadm getsysinfo -w                                         # expect: Recovery Action = None
racadm set iDRAC.ServiceModule.WatchdogState Disabled        # to turn it off
```

## Ubuntu 24 package

`dcism_5.4.0.0-3646.ubuntu24_amd64.deb` is linked against OpenSSL 3 and would not need `libssl1.1`, but it is untested here and users report mixed results on Proxmox 9, including boot problems. See the README.
