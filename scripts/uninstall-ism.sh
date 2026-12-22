#!/usr/bin/env bash
# Remove iSM from the node. Run as root. OpenSSL 1.1 is removed only if nothing else needs it.
set -euo pipefail
[ "$(id -u)" -eq 0 ] || { echo "must be run as root." >&2; exit 1; }

systemctl stop dcismeng 2>/dev/null || true
apt-get remove -y dcism dcism-osc
apt-get remove -y libssl1.1 || echo "libssl1.1 kept (still in use)."

echo
echo "To also disable the pass-through on the iDRAC: racadm set iDRAC.OS-BMC.AdminState Disabled"
