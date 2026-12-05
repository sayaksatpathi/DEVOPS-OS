# DevOS — Install & Quickstart (experimental)

> Experimental. Not yet tested on physical hardware — use a VM or a spare computer.

## 1. Download & verify a release
From https://github.com/sayaksatpathi/DEVOPS-OS/releases:
```bash
sha256sum -c devos-<version>-amd64.qcow2.sha256
cosign verify-blob \
  --certificate devos-<version>-amd64.qcow2.pem \
  --signature   devos-<version>-amd64.qcow2.sig \
  --certificate-identity-regexp 'https://github.com/sayaksatpathi/DEVOPS-OS/.*' \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com \
  devos-<version>-amd64.qcow2
```

## 2a. Run the cloud image (QEMU/UEFI)
```bash
qemu-system-x86_64 -machine q35 -accel kvm -cpu host -m 4096 \
  -drive if=pflash,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd \
  -drive if=pflash,format=raw,file=OVMF_VARS.fd \
  -drive file=devos-<version>-amd64.qcow2,if=virtio \
  -netdev user,id=n0 -device virtio-net-pci,netdev=n0
```
Provide your own cloud-init `user-data` (SSH key) to log in — SSH is key-only by default.

## 2b. Install on your computer — the Desktop ISO (recommended for everyone)
`devos-desktop-amd64.iso` is Ubuntu's own graphical installer, with DevOS added at the end:

1. Write the ISO to a USB stick (balenaEtcher or Rufus on Windows) and boot from it.
2. Choose **Try** to use it without changing anything, or **Install**.
3. Everything is done with the mouse: language, Wi-Fi, **Install alongside Windows** (keep
   Windows and choose at startup) or erase the disk, optional **disk encryption** with your own
   passphrase, and your account.
4. Stay connected to the internet: at the end DevOS adds the office suite, codecs, app store,
   backups, drivers and security settings.
5. After the first login, **DevOS Welcome** offers a Windows-style taskbar, backups, Steam and
   Microsoft fonts — one click each.

> The Desktop ISO is about 6 GB, over GitHub's 2 GB limit for release files, so it is
> published as a CI build artifact (or on a mirror), not on the Releases page.

## 2c. Server-style installer (keyboard-only)
`devos-installer-amd64.iso` is a guided text installer, for servers and advanced users:

1. Write the ISO to a USB stick (balenaEtcher or Rufus on Windows, `dd` on Linux) and boot from it.
2. The installer **asks** for your language, keyboard, network (Wi-Fi works here), your name,
   username and password, and which disk to install on.
3. On the storage screen, tick **encrypt the disk** to protect your files if the computer is
   lost or stolen, and choose **your own** passphrase. You'll type it at every boot — don't lose it.
4. **Stay connected to the internet** during the install: it downloads the desktop, the app
   store and the right drivers for your hardware.
5. Reboot, remove the USB stick, and log in. You get a GNOME desktop with an app store (Flathub),
   automatic security updates, firmware updates and the DevOps tools.

> The storage screen erases whatever disk you pick. Back up first, and while DevOS is
> experimental, prefer a spare computer or disk. It has not yet been tested on many machines —
> please file a **Hardware report** issue (works or not) so others know what runs.

For engineers, more tooling is one command away: `devos profile apply kubernetes --confirm`,
`devos profile apply infra --confirm`.

## 3. Use the engine
```bash
devos doctor
devos profile list
devos profile apply core           # dry run
devos profile apply core --confirm # install
devos profile lock core            # record exact versions
devos update --system              # preview OS updates
```

See docs/ for architecture, security, and the production roadmap.
