# Packages

**English** | [Français](README.fr.md)

| File | Version | Origin | License |
|---|---|---|---|
| `libssl1.1_1.1.1w-0+deb11u1_amd64.deb` | 1.1.1w-0+deb11u1 | Debian 11, `https://deb.debian.org/debian/pool/main/o/openssl/` (checksum matches the `bullseye/main/binary-amd64/Packages` index) | OpenSSL / SSLeay |
| `dcism-osc_7.4.0.0_amd64.deb` | 7.4.0.0 | Dell, shipped with iSM 5.4.0 | Dell, proprietary |
| `dcism_5.4.0.0-3646.debian11_amd64.deb` | 5.4.0.0-3646.debian11 | Dell, iSM 5.4.0 for Debian 11 | Dell, proprietary |

SHA-256 checksums are in [SHA256SUMS](SHA256SUMS). To verify:

```bash
cd packages && sha256sum -c SHA256SUMS
```

To get the Dell packages:
1. Download iDRAC Service Module 5.4.0 for Debian 11 from Dell's support site (the "Drivers & Downloads" page for your server).
2. Put both `.deb` files in this folder.
3. Verify their checksums.

`scripts/install-ism.sh` downloads `libssl1.1` from Debian by itself if it is missing.

> **The Dell packages are not included in this repository** (Dell proprietary license). Download them from Dell as described above. **If they ever disappear from Dell's site, please open an issue** on this repository: a solution will be considered then.
