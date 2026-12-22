# iSM messages seen

**English** | [Français](messages.fr.md)

Every message iSM logged in the systemd journal on three nodes (`journalctl -u dcismeng -o cat`), from March 2025 to December 2026. The count is the total across all three nodes.

| ID | Count | Message | Meaning / what to do |
|---|---|---|---|
| `ISM0000` | 33 | The iDRAC Service Module is started on the operating system (OS) of server. | Service started. Normal. |
| `ISM0002` | 4 | The OS to iDRAC Pass-through is disabled. The iDRAC Service Module is currently enabling the OS to iDRAC Pass-through in the USB NIC mode. | iSM is enabling `iDRAC.OS-BMC.AdminState`. Normal on first start. If it is **not** followed by `ISM0047` within about 2 min, see [troubleshooting](troubleshooting.md#limited-functionality-mode-no-connection-to-the-idrac). |
| `ISM0047` | 30 | The iDRAC Service Module (iSM) successfully connected with iDRAC using IPv4 protocol. *(or …IPv6 protocol.)* | Connected to the iDRAC. IPv4 or IPv6 both work. |
| `ISM0004` | 30 | The iDRAC Service Module has successfully started communication with iDRAC. | **The message to look for**: everything works. |
| `ISM0013` | 2 | The feature Lifecycle Log Replication is enabled. | `LCLReplication` was just enabled on the iDRAC. Normal. |
| `ISM0006` | 14 | The iDRAC Service Module is unable to communicate with iDRAC using the OS to iDRAC Pass-through channel. | The USB link is not answering. Repeats every few minutes. See below. |
| `ISM0057` | 3 | The iDRAC Service Module is running with Limited Functionality Mode hence some features are unavailable. Possible reasons are: 1) OS-to-BMC Passthrough setting in iDRAC is disabled 2) USBNIC interface on the host OS does not have a configured IP address. | iSM is running but not connected to the iDRAC. See below. |
| `ISM0010` | 7 | The iDRAC Service Module received a request from the server operating system (OS) to stop the services of Service Module. | Service stopped (shutdown, `systemctl stop/restart`). Normal. |
| `ISM0012` | 8 | The iDRAC Service Module is successfully ended on the server operating system (OS). | Service ended cleanly. Normal. |

## Sequences

**Normal boot** (4 to 6 s):

```
ISM0000  started
ISM0047  connected (IPv4 or IPv6)
ISM0004  communication started
```

**First start after install:**

```
ISM0000  started
ISM0002  enabling the pass-through
ISM0047  connected        (about 1 min later)
ISM0004  communication started
```

**Problem:**

```
ISM0000  started
ISM0002  enabling the pass-through
ISM0057  Limited Functionality Mode
ISM0006  unable to communicate …     (repeats)
```

What to do, in this order:
1. Check that the host has an `idrac` interface: `ip -br addr show idrac`.
2. `ping 169.254.0.1`. An ARP entry stuck at `INCOMPLETE` means the iDRAC side is not answering.
3. On the iDRAC, `racadm get iDRAC.OS-BMC` should show `AdminState=Enabled`.
4. Reset the iDRAC side: `racadm set iDRAC.OS-BMC.AdminState Disabled`, wait about 15 s, then `racadm set iDRAC.OS-BMC.AdminState Enabled`. Then run `systemctl restart dcismeng` on the host.
5. Seen once on its own: the next boot fixed it.

**Missing library: no `ISM` message at all.** You only get:

```
systemd[1]: Starting dcismeng.service - iDRAC Service Module...
systemd[1]: dcismeng.service: Deactivated successfully.
systemd[1]: Started dcismeng.service - iDRAC Service Module.
```

The daemon cannot load `libcrypto.so.1.1` and exits before it can log anything. See [troubleshooting](troubleshooting.md).
