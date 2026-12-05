#!/usr/bin/env bash
# Build the DevOS DESKTOP installer ISO: the official Ubuntu 26.04 Desktop ISO — graphical
# installer with "Try Ubuntu", Wi-Fi, "Install alongside Windows" and optional encryption —
# plus /autoinstall.yaml at the ISO root, which adds DevOS at the end of the install.
# The original boot setup (UEFI + BIOS, Secure Boot) is preserved via xorriso replay.
#
#   INTERACTIVE=1  the ISO for people: devos-desktop-amd64.iso. Every installer screen is shown
#                  as usual; boot menu untouched. No secrets inside.
#                  Default profiles: everyday,core,containers.
#   default        unattended CI TEST ISO: devos-desktop-autoinstall-test-amd64.iso. WIPES the
#                  first disk without asking — never distribute. Random password per build.
#                  Default profiles: everyday,core.
set -euo pipefail

here="$(cd "$(dirname "$0")/.." && pwd)"
cd "$here"
out="image/out"
mkdir -p "$out"

base="https://releases.ubuntu.com/26.04"
echo "== [1/5] find + download the official Ubuntu Desktop ISO =="
curl -fL --retry 3 "$base/SHA256SUMS" -o "$out/SHA256SUMS.desktop"
line="$(grep -E 'desktop-amd64\.iso$' "$out/SHA256SUMS.desktop" | head -1)"
[ -n "$line" ] || { echo "ERROR: no desktop-amd64 ISO in $base/SHA256SUMS"; exit 1; }
want="$(echo "$line" | awk '{print $1}')"
name="$(echo "$line" | awk '{print $2}' | tr -d '*')"
src="$out/ubuntu-desktop.iso"
if [ -f "$src" ] && echo "${want}  ${src}" | sha256sum -c --status -; then
  echo "   reusing verified $src ($name)"
else
  curl -fL --retry 3 "$base/$name" -o "$src"
fi

echo "== [2/5] verify ISO checksum =="
echo "${want}  ${src}" | sha256sum -c -

echo "== [3/5] autoinstall.yaml + DevOS source =="
ai="$out/desktop-autoinstall.yaml"
if [ "${INTERACTIVE:-0}" = "1" ]; then
  echo "   INTERACTIVE: user ISO — every installer screen shown; DevOS added at the end"
  PROFILES="${1:-everyday,core,containers}"
  iso_name="devos-desktop-amd64.iso"
  sed -e "s|__PROFILES__|${PROFILES//,/ }|g" image/autoinstall/desktop-user.yaml > "$ai"
else
  echo "   TEST ISO: unattended desktop install (wipes the disk)"
  PROFILES="${1:-everyday,core}"
  iso_name="devos-desktop-autoinstall-test-amd64.iso"
  test_pw="$(openssl rand -hex 12)"
  ( umask 077; printf 'user=devos\npassword=%s\n' "$test_pw" > "$out/test-credentials" )
  pwhash="$(openssl passwd -6 "$test_pw")"
  sed -e "s|__PROFILES__|${PROFILES//,/ }|g" \
      -e "s|__PWHASH__|${pwhash//|/\\|}|g" \
      image/autoinstall/desktop-ci.yaml > "$ai"
fi
grep -q '__[A-Z]*__' "$ai" && { echo "ERROR: unfilled placeholder in $ai"; exit 1; }
git -c safe.directory="$PWD" describe --tags --always > .devos-version 2>/dev/null || rm -f .devos-version  # read by devos-update
tar czf "$out/devos-src.tar.gz" --exclude=.git --exclude='image/out' .

maps=(-map "$ai" /autoinstall.yaml -map "$out/devos-src.tar.gz" /devos-src.tar.gz)
echo "== [4/5] boot menu =="
if [ "${INTERACTIVE:-0}" = "1" ]; then
  echo "   unchanged (people see the normal Try / Install menu)"
else
  # CI: start the automatic install without the "Continue with autoinstall?" prompt.
  rm -f "$out/grub.cfg"
  xorriso -osirrox on -indev "$src" -extract /boot/grub/grub.cfg "$out/grub.cfg"
  sed -i -E 's#(linux\s+/casper/[^ ]*vmlinuz[^\n]*)#\1 autoinstall#' "$out/grub.cfg"
  sed -i -E 's/set timeout=[0-9]+/set timeout=1/' "$out/grub.cfg"
  grep -q ' autoinstall' "$out/grub.cfg" || { echo "ERROR: could not patch the kernel line in grub.cfg"; exit 1; }
  maps+=(-map "$out/grub.cfg" /boot/grub/grub.cfg)
fi

echo "== [5/5] repack ISO (boot preserved) =="
iso="$out/$iso_name"
rm -f "$iso"
xorriso -indev "$src" -outdev "$iso" -boot_image any replay "${maps[@]}" -end
( cd "$out" && sha256sum "$iso_name" | tee "$iso_name.sha256" )
echo "built: $iso"
