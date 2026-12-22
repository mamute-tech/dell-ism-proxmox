#!/usr/bin/env bash
# Install Dell iDRAC Service Module (iSM) 5.4.0 on Proxmox VE 9 (Debian 13).
# Run as root on the node, from the repository root:  ./scripts/install-ism.sh
# packages/ must contain the three .deb files listed in packages/SHA256SUMS.
set -euo pipefail

DIR="$(cd "$(dirname "$0")/.." && pwd)/packages"
LIBSSL="libssl1.1_1.1.1w-0+deb11u1_amd64.deb"
LIBSSL_URL="https://deb.debian.org/debian/pool/main/o/openssl/${LIBSSL}"
OSC="dcism-osc_7.4.0.0_amd64.deb"
ISM="dcism_5.4.0.0-3646.debian11_amd64.deb"

info() { printf '\n==> %s\n' "$*"; }
die()  { printf '\nERROR: %s\n' "$*" >&2; exit 1; }

[ "$(id -u)" -eq 0 ] || die "must be run as root."
command -v pveversion >/dev/null || echo "Warning: pveversion not found, this may not be a Proxmox node."
grep -q 'VERSION_CODENAME=trixie' /etc/os-release || echo "Warning: not Debian 13 (trixie), untested."
lsusb 2>/dev/null | grep -q '413c:a102' || echo "Warning: iDRAC virtual NIC (USB 413c:a102) not seen yet; it appears once the pass-through is enabled."

cd "$DIR"

if [ ! -f "$LIBSSL" ]; then
    info "Downloading ${LIBSSL} from Debian"
    curl -fsSLo "$LIBSSL" "$LIBSSL_URL"
fi
for f in "$OSC" "$ISM"; do
    [ -f "$f" ] || die "$f missing in $DIR (Dell package, see packages/README.md)."
done

info "Checking SHA-256 checksums"
sha256sum -c SHA256SUMS

export DEBIAN_FRONTEND=noninteractive

info "1/3 OpenSSL 1.1 (required by the iSM binaries)"
apt-get install -y "./$LIBSSL" </dev/null

info "2/3 iSM and OS collector"
if dpkg -s dcism >/dev/null 2>&1; then
    apt-get install -y --reinstall "./$OSC" "./$ISM" </dev/null
else
    apt-get install -y "./$OSC" "./$ISM" </dev/null
fi

info "3/3 Starting the service"
systemctl enable --now dcismeng
systemctl restart dcismeng

info "Waiting for the connection to the iDRAC (up to 3 minutes)"
start="$(date '+%Y-%m-%d %H:%M:%S')"
for _ in $(seq 1 36); do
    if journalctl -u dcismeng --since "$start" --no-pager | grep -q 'successfully started communication with iDRAC'; then
        journalctl -u dcismeng --since "$start" --no-pager | grep -oE 'The iDRAC Service Module.*'
        info "iSM connected to the iDRAC."
        exit 0
    fi
    sleep 5
done

journalctl -u dcismeng --since "$start" --no-pager | grep -oE 'The iDRAC Service Module.*' || true
cat <<'EOF'

iSM is running but not connected to the iDRAC yet.
See docs/troubleshooting.md, "Limited Functionality Mode". On the iDRAC:
  racadm set iDRAC.OS-BMC.AdminState Disabled
  racadm set iDRAC.OS-BMC.AdminState Enabled
then on the host: systemctl restart dcismeng
EOF
exit 2
