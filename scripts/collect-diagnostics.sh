#!/usr/bin/env bash
# Collect iSM diagnostics to attach to an issue. Run as root on the node.
# Hostname, FQDN, MAC addresses, IPv4 addresses outside 169.254.0.0/16 and serial-like strings are masked
# (package version lines are left as is).
# Output: ./ism-diagnostics-<date>.txt  (review it before sharing)
set -uo pipefail

OUT="ism-diagnostics-$(date +%Y%m%d-%H%M%S).txt"
HN="$(hostname -s 2>/dev/null)"; FQDN="$(hostname -f 2>/dev/null)"

mask() {
    sed -E \
        -e "s/${FQDN:-__none__}/<fqdn>/g" -e "s/${HN:-__none__}/<host>/g" \
        -e 's/([0-9a-fA-F]{2}:){5}[0-9a-fA-F]{2}/<mac>/g' \
        -e '/^(ii|rc) |[0-9] (install|upgrade|remove) /!{/169\.254\./!s/\b([0-9]{1,3}\.){3}[0-9]{1,3}\b/<ipv4>/g}' \
        -e 's/(Service Tag|Serial( Number)?|SerialNumber)([[:space:]]*[:=][[:space:]]*)[^[:space:]]+/\1\3<masked>/Ig'
}

section() { printf '\n===== %s =====\n' "$1"; }

{
    section "Date"; date -u
    section "Proxmox / OS"
    pveversion 2>/dev/null || echo "pveversion not found"
    grep -E '^(PRETTY_NAME|VERSION_CODENAME)=' /etc/os-release
    uname -r
    section "Server"
    for f in sys_vendor product_name bios_version; do printf '%s: %s\n' "$f" "$(cat /sys/class/dmi/id/$f 2>/dev/null)"; done
    section "Packages"
    dpkg -l 'dcism*' 'libssl1.1' 'libssl3*' 'libcurl4*' 'libcurl3*gnutls' 'usbutils' 'net-tools' 'srvadmin-*' 2>/dev/null | awk '/^(ii|rc)/{print $1, $2, $3}'
    section "Service"
    systemctl is-enabled dcismeng 2>&1; systemctl is-active dcismeng 2>&1
    systemctl status dcismeng --no-pager -l 2>&1 | head -15
    section "Missing libraries"
    for b in /opt/dell/srvadmin/iSM/bin/Invoke-iSMPKIHelper /opt/dell/srvadmin/iSM/sbin/dsm_ism_srvmgrd /opt/dell/srvadmin/iSM/lib64/dcism/ismmutlogger; do
        [ -e "$b" ] || { echo "$b: absent"; continue; }
        m="$(ldd "$b" 2>&1 | grep 'not found')"; echo "$b: ${m:-OK}"
    done
    section "USB (iDRAC virtual NIC 413c:a102)"
    lsusb 2>/dev/null | grep -i '413c' || echo "no Dell USB device"
    section "idrac interface"
    ip -br addr show idrac 2>&1
    ip neigh show dev idrac 2>&1
    ip route 2>/dev/null | grep -E '169\.254|idrac'
    ping -c2 -W1 169.254.0.1 2>&1 | tail -2
    section "Proxmox firewall"
    pve-firewall status 2>&1
    section "iSM journal (current boot)"
    journalctl -u dcismeng -b --no-pager -o short-iso 2>&1 | sed -E 's/\[iSM@[^]]*\] ?//' | tail -40
    section "iSM message counts (all boots)"
    journalctl -u dcismeng --no-pager -o cat 2>/dev/null | grep -oE '^ISM[0-9]{4}' | sort | uniq -c
    section "dpkg log (iSM related)"
    zgrep -hE ' (install|upgrade|remove) (dcism|libssl1.1|srvadmin)' /var/log/dpkg.log* 2>/dev/null | sort | tail -20
} 2>&1 | mask > "$OUT"

echo "Written: $OUT"
echo "Review it before sharing. Also add from the iDRAC (SSH):"
echo "  racadm getversion ; racadm get iDRAC.ServiceModule ; racadm get iDRAC.OS-BMC"
