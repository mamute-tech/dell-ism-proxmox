#!/usr/bin/env bash
# Show the iSM status on the node. Run as root.
set -uo pipefail

echo "== Packages"
dpkg -l dcism dcism-osc libssl1.1 2>/dev/null | awk '/^ii/{print "  " $2, $3}'

echo "== Service"
printf '  dcismeng: %s (enabled at boot: %s)\n' "$(systemctl is-active dcismeng)" "$(systemctl is-enabled dcismeng 2>/dev/null)"

echo "== Libraries"
if ldd /opt/dell/srvadmin/iSM/bin/Invoke-iSMPKIHelper 2>/dev/null | grep -q 'not found'; then
    ldd /opt/dell/srvadmin/iSM/bin/Invoke-iSMPKIHelper | grep 'not found' | sed 's/^/  missing: /'
else
    echo "  OK"
fi

echo "== Host <-> iDRAC pass-through"
ip -br addr show idrac 2>/dev/null | sed 's/^/  /' || echo "  no idrac interface"
ip neigh show dev idrac 2>/dev/null | sed 's/^/  neighbour: /'

echo "== Latest iSM messages (this boot)"
journalctl -u dcismeng -b --no-pager 2>/dev/null | grep -oE 'The iDRAC Service Module.*' | tail -5 | sed 's/^/  /'

echo
echo "On the iDRAC (SSH): racadm get iDRAC.ServiceModule   -> ServiceModuleState=Running"
