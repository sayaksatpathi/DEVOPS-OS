## DevOS — experimental

> ⚠️ **Alpha. Tested in virtual machines only, not yet on real PCs.** Try it in a VM or on a
> spare computer first. Back up anything you care about before installing next to Windows.

DevOS is Ubuntu 26.04 LTS with everything set up for you: office, codecs, app store,
backups, daily restore points, security hardening, automatic updates — and, with one tick, a
full DevOps toolchain (Kubernetes, Terraform, cloud CLIs, VS Code, ...). See the
[README](https://github.com/sayaksatpathi/DEVOPS-OS#readme).

### Which file?

| File | For |
|---|---|
| **`devos-desktop-<version>-amd64.iso.part0/1/2/3`** | **Most people.** The graphical installer: try it first, install alongside Windows, optional disk encryption. Download all parts and join them (below). |
| `devos-<version>-amd64.qcow2` | A ready-made cloud/VM image (server, no desktop). |
| `devos-src-<version>.tar.gz` | Source, used by installed systems to update themselves (`devos-update`). |

### Join the Desktop ISO parts (GitHub allows at most 2 GB per file)

**Windows** (Command Prompt, in your Downloads folder):
```
copy /b devos-desktop-<version>-amd64.iso.part0 + devos-desktop-<version>-amd64.iso.part1 + devos-desktop-<version>-amd64.iso.part2 + devos-desktop-<version>-amd64.iso.part3 devos-desktop-<version>-amd64.iso
certutil -hashfile devos-desktop-<version>-amd64.iso SHA256
```
Compare the printed hash with the one in `devos-desktop-<version>-amd64.iso.sha256`. (If there
are only three parts, leave out `part3`.)

**Linux / macOS:**
```bash
cat devos-desktop-<version>-amd64.iso.part* > devos-desktop-<version>-amd64.iso
sha256sum -c devos-desktop-<version>-amd64.iso.sha256
```

Then write the ISO to a USB stick (8 GB or larger) with **Rufus** or **balenaEtcher** and boot
from it. Step by step: [install guide](https://github.com/sayaksatpathi/DEVOPS-OS/blob/main/docs/install-guide.md).

### Check it really came from this project (optional)
Every file is signed in CI with Sigstore (keyless). With `cosign` installed:
```bash
cosign verify-blob \
  --certificate FILE.pem --signature FILE.sig \
  --certificate-identity-regexp '^https://github.com/sayaksatpathi/DEVOPS-OS/' \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com \
  FILE
```
A SLSA build-provenance attestation, an SBOM and a CVE scan are attached as well.

### Known limits
- Not tested on physical hardware yet — please report how it went:
  [hardware report](https://github.com/sayaksatpathi/DEVOPS-OS/issues/new?template=hardware_report.md).
- Won't run: Adobe apps, desktop Microsoft Office, games with kernel anti-cheat.
- Not included yet: Azure CLI; k9s, minikube (no upstream signatures to verify).
- `DevOS` is a provisional name.
