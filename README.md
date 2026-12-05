# DevOS

> **Status: Alpha — experimental, use at your own risk.** Latest release:
> [`v0.1.0-alpha6`](https://github.com/sayaksatpathi/DEVOPS-OS/releases). The installer ISO is
> built, signed, and verified in CI (UEFI boot, Secure Boot, install → reboot → login, encrypted
> install + unlock, OS upgrade) — **in virtual machines only**. It has **not** been tested on
> physical hardware. Do not install it on a disk holding data you need.

`DevOS` (provisional name — subject to trademark, domain, and branding review) is a
planned DevOps-specialized **workstation operating system** built on **Ubuntu 26.04 LTS
Desktop** ("Resolute Raccoon"). Its goal is a general-purpose Ubuntu workstation whose
DevOps toolchains and configuration can be **reconstructed from documented,
version-controlled declarations and verified software inputs**, while the underlying OS
remains understandable, secure, maintainable, and recoverable.

This is **not** a DevOps tool bundle, a terminal app, a theme, or an installer script. It
accounts for the full OS lifecycle: firmware/boot, kernel, hardware, services, storage,
accounts, networking, desktop, packaging, updates, diagnostics, installation, and recovery.

## Who it's for

- **Everyone switching from Windows:** Ubuntu's graphical installer (try before installing,
  install alongside Windows, optional disk encryption), then a GNOME desktop with an office
  suite that opens Word/Excel/PowerPoint files, video and music codecs, an app store (Flathub),
  file backups, system restore points, scanner and camera apps, phone link, automatic security
  updates, firmware updates, automatic drivers and daily restore points. A first-login
  **Welcome** app copies your files over from Windows and offers a Windows-style taskbar,
  Bengali/Hindi typing, Windows programs (Bottles), Steam, Epic/GOG games and Microsoft fonts.
- **Won't run:** Adobe apps, desktop Microsoft Office, and online games with kernel
  anti-cheat (Valorant, Fortnite, ...). Most Steam games work.
- **DevOps engineers:** the same desktop; one tick in Welcome (or `devos profile apply <name>
  --confirm`) installs the toolchain, every upstream binary signature-verified:

  | Profile | Tools |
  |---|---|
  | `containers` | Podman, `docker` command, docker-compose files, Buildah, Skopeo |
  | `kubernetes` | kubectl, Helm, Flux, kind, Kustomize, kubectx/kubens |
  | `infra` | OpenTofu, Terraform, Packer, Vault, Ansible, ansible-lint |
  | `cloud` | AWS CLI v2, Google Cloud CLI *(Azure CLI: not yet)* |
  | `dev` | VS Code, gcc/make, Go, Node.js, Python venv/pipx, GitHub CLI, Git LFS, pre-commit, direnv |
  | `secops` | Trivy, SOPS, age, cosign, ShellCheck |
  | `ops` | tmux, htop, ripgrep, fzf, yq, dig, nmap, tcpdump, mtr, HTTPie | Machines are reproducible from version-controlled
  profiles, and drift is detectable with `devos drift check <profile>`.

### Why not just install Ubuntu?

Everything DevOS adds could be done on Ubuntu by hand. DevOS is for people who don't want to:

| You'd otherwise have to | DevOS |
|---|---|
| Find and install an office suite, codecs, Flathub, backups, scanner and camera apps one by one | Installed during setup |
| Turn on the firewall, SSH key-only, auditd; turn off telemetry; set up automatic security updates | On by default, re-applied by every DevOS update |
| Set up restore points (Timeshift) and remember to keep them | Daily and automatic; pauses when free space is low |
| Copy your files from Windows, add Bengali/Hindi keyboards, set up Bottles, Steam, Heroic, a bottom taskbar | One tick each in the Welcome app |
| Install a DevOps toolchain and keep every machine on the same versions | `devos profile apply`, pinned + verified; `devos drift check` shows what changed |
| Trust a random setup script | Every release signed (Sigstore), with an SBOM and a weekly CVE watch |

What it's **not**: a different OS underneath. It is Ubuntu 26.04 LTS — same kernel, same
drivers, same apps, same 5+ years of Ubuntu security updates. If DevOS stopped tomorrow, your
machine keeps working and updating as plain Ubuntu.

How to install: [`docs/install-guide.md`](docs/install-guide.md). What's built and tested per
subsystem: [`STATUS.md`](STATUS.md).

## Governance & safety (summary)

- Builds/installs/boot tests run **only in disposable, isolated sandbox VMs** — never against
  the host or a real disk.
- No `curl | bash`; artifacts are downloaded from approved sources and verified by
  signature/checksum before use.
- No secrets, keys, or machine identity in source or images.
- No public release, production signing, domain registration, paid infrastructure, or
  physical-hardware testing without explicit approval.
- Features are marked honestly: `implemented` / `tested` / `partially tested` / `planned` /
  `experimental` / `blocked` / `unsupported`. Empty files are never reported as complete work.

## The full-OS vision (and where we are on it)

The goal is that **downloading DevOS gives you a complete operating system that boots and
runs like Ubuntu, with the DevOps toolchains already installed** — not a script you run
afterward. DevOS is an Ubuntu 26.04.1 **derivative**: it boots exactly like Ubuntu (GRUB →
signed kernel → systemd → GNOME); what's different is that the tools are baked in and
reproducible. How that image is built — packages baked into the ISO, or applied at first
boot — is documented in [`docs/build-and-release.md`](docs/build-and-release.md).

**Today:**

| Works and is tested in CI | Not done yet |
|---|---|
| `devos` engine: profiles, lockfiles, apply/remove/rollback/drift/doctor/diag (unit-tested) | Testing on physical machines |
| Guided installer ISO: asks for account, disk and optional encryption — no built-in passwords | Trademark clearance (`DevOS` is a provisional name) |
| Secure Boot, LUKS unlock at boot, install → reboot → login, OS upgrade (QEMU/OVMF) | Human accessibility / audio / printing QA |
| Hardening defaults: firewall, sysctl, SSH key-only, auditd, telemetry off, daily security updates | A second maintainer |
| Signed releases (Sigstore/cosign), SLSA provenance, SBOM, CVE + license scans (CVE scans real since 2026-12-05; earlier ones checked no packages) | Testing the guided (interactive) install end-to-end — CI can't click through it |
| Weekly automated security watch (opens an issue when a release needs rebuilding) | |

The production roadmap is in [`docs/production-path.md`](docs/production-path.md).

## Try the engine (any Ubuntu, including WSL)

```bash
PYTHONPATH=packages/cli DEVOS_ROOT=$PWD python3 -m devos doctor
PYTHONPATH=packages/cli DEVOS_ROOT=$PWD python3 -m devos profile validate --all
PYTHONPATH=packages/cli DEVOS_ROOT=$PWD python3 -m devos profile apply core      # dry run
```

## Open source & contributing

DevOS is open source under **MIT OR Apache-2.0**, so anyone can read, build, extend, and upgrade it. See
[`CONTRIBUTING.md`](CONTRIBUTING.md) to get started, [`CODE_OF_CONDUCT.md`](CODE_OF_CONDUCT.md)
for community norms, and [`SECURITY.md`](SECURITY.md) to report vulnerabilities. CI runs the
unit tests and profile validation on every pull request.

## Repository layout

- `packages/cli/` — the `devos` engine (Python) and its unit tests
- `profiles/`, `locks/` — declarative profiles and pinned lockfiles
- `provision/ansible/` — roles the engine runs (apt, binaries, hardening, CA, branding)
- `image/` — cloud image + installer ISO builds, autoinstall configs, VM boot tests
- `packaging/apt-repo/` — signed apt repository tooling
- `tests/`, `tools/` — hardware collection harness, license inventory, helpers
- `docs/` — architecture, threat model, runbooks, release gates

See [`STATUS.md`](STATUS.md) for per-subsystem status.

## License

DevOS's own code and docs are dual-licensed under either of

- **MIT License** ([`LICENSE-MIT`](LICENSE-MIT)), or
- **Apache License 2.0** ([`LICENSE-APACHE`](LICENSE-APACHE)),

at your option. MIT is the simplest and most permissive; Apache-2.0 adds an explicit patent
grant. Unless you explicitly state otherwise, any contribution you submit is dual-licensed the
same way, with no additional terms.

These licenses cover **DevOS's own files only**. A built **image** also contains Ubuntu and
third-party packages, each under its own license (listed per package in the release's
`license-inventory.tsv` and SBOM). The `DevOS`/`DEVOPS-OS` name is provisional and not
trademark-cleared.
