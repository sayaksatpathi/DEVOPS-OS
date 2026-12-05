#!/usr/bin/env bash
# Post-install steps shared by EVERY DevOS installer: the interactive ISO people download and
# the unattended CI test ISOs. One script, so CI exercises exactly what real users get.
# Runs inside the installed system (curtin in-target), as root.
#
# Never writes to a serial port: real PCs often have none, and a failed write aborts the install.
# usage: devos-late.sh "<space-separated profiles>"
set -euo pipefail
profiles="${1:?usage: devos-late.sh \"<space-separated profiles>\"}"
cd /opt/devos
export PYTHONPATH=/opt/devos/packages/cli DEVOS_ROOT=/opt/devos DEBIAN_FRONTEND=noninteractive
# The installer's chroot has no locale set; Ansible refuses to run without a UTF-8 one.
export LC_ALL=C.UTF-8 LANG=C.UTF-8

# The engine applies profiles with Ansible. The server installer adds it via `packages:`; the
# Ubuntu Desktop installer has no such step, so install it here when missing.
if ! command -v ansible-playbook >/dev/null 2>&1; then
  apt-get update -q && apt-get install -y -q ansible-core
fi

for p in $profiles; do
  python3 -m devos profile apply "$p" --confirm
done

# Baseline hardening: firewall, sysctl, SSH key-only, automatic security updates, auditd.
ANSIBLE_ROLES_PATH=/opt/devos/provision/ansible/roles \
  ansible-playbook -i localhost, -c local provision/ansible/playbooks/harden.yml

# Put `devos` on every user's PATH.
cat > /usr/local/bin/devos <<'EOF'
#!/bin/sh
PYTHONPATH=/opt/devos/packages/cli DEVOS_ROOT=/opt/devos exec python3 -m devos "$@"
EOF
chmod 0755 /usr/local/bin/devos

# DevOS updates itself: weekly, signature-verified (see image/update/devos-update).
mkdir -p /var/lib/devos && echo "$profiles" > /var/lib/devos/profiles
install -m 0755 /opt/devos/image/update/devos-update /usr/local/sbin/devos-update
install -m 0644 /opt/devos/image/update/devos-update.service /opt/devos/image/update/devos-update.timer /etc/systemd/system/
systemctl enable devos-update.timer

# Desktop installs: let NetworkManager own all networking, so Wi-Fi and wired connections are
# managed from GNOME Settings like on any Ubuntu desktop (the server installer defaults to
# systemd-networkd, which GNOME cannot configure).
if [ -x /usr/sbin/NetworkManager ]; then
  printf 'network:\n  version: 2\n  renderer: NetworkManager\n' > /etc/netplan/01-network-manager-all.yaml
  chmod 0600 /etc/netplan/01-network-manager-all.yaml
fi

# Desktop: the first-login Welcome app (taskbar layout, backups, Steam, fonts).
if command -v gnome-shell >/dev/null 2>&1; then
  install -m 0755 /opt/devos/image/desktop/devos-welcome /usr/local/bin/devos-welcome
  install -m 0644 /opt/devos/image/desktop/devos-welcome.desktop /usr/share/applications/devos-welcome.desktop
  install -D -m 0644 /opt/devos/image/desktop/devos-welcome-autostart.desktop /etc/xdg/autostart/devos-welcome.desktop
fi

# Automatic system restore points (Timeshift), checked hourly, taken daily.
if command -v timeshift >/dev/null 2>&1; then
  install -m 0755 /opt/devos/image/desktop/devos-snapshot /usr/local/sbin/devos-snapshot
  echo '17 * * * * root /usr/local/sbin/devos-snapshot >/dev/null 2>&1' > /etc/cron.d/devos-snapshot
  chmod 0644 /etc/cron.d/devos-snapshot
fi

# Everyday desktop extras. Best-effort: an install without internet must still finish.
if command -v flatpak >/dev/null 2>&1; then
  flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo \
    || echo "devos-late: Flathub not added (offline?) — add later: flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo"
fi
if command -v ubuntu-drivers >/dev/null 2>&1; then
  # Installs the recommended drivers for THIS machine's hardware (e.g. NVIDIA, Wi-Fi, Broadcom).
  ubuntu-drivers install \
    || echo "devos-late: driver auto-install failed — use 'Additional Drivers' after first boot"
fi

echo "devos-late: done (profiles: $profiles)"
