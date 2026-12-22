---
name: Test report / problem (Rapport d'essai / problème)
about: Share a result (working or not) or ask for help / Partager un résultat (fonctionne ou non) ou demander de l'aide
title: "[report] <server> / iDRAC <version> / Proxmox <version>"
labels: report
---

**Result / Résultat:** works / does not work (fonctionne / ne fonctionne pas)

| | |
|---|---|
| Server / Serveur (model, BIOS) | |
| iDRAC (7/8/9, firmware, license) | |
| Proxmox VE (`pveversion`) | |
| Kernel / Noyau (`uname -r`) | |
| iSM build / Version iSM (debian11, ubuntu24…) | |
| `libssl1.1` installed / installé | yes / no |
| Proxmox firewall / Pare-feu Proxmox | enabled / disabled |
| Old iSM or OMSA previously installed / Ancien iSM ou OMSA installé avant | |

**What you did / Ce que vous avez fait:**

**What you see / Ce que vous observez** (last `ISM` messages from `journalctl -u dcismeng`):

```
```

**Diagnostics** (`./scripts/collect-diagnostics.sh`, review before pasting / relire avant de coller):

<details><summary>ism-diagnostics.txt</summary>

```
```

</details>

**From the iDRAC / Depuis l'iDRAC** (`racadm get iDRAC.ServiceModule`, `racadm get iDRAC.OS-BMC`):

```
```
