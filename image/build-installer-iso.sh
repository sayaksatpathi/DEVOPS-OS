#!/usr/bin/env bash
# Build a DevOS installer ISO: the official Ubuntu 26.04 live-server ISO with an
# embedded autoinstall config that installs Ubuntu and bakes in the selected DevOS
# profiles. The original boot setup (UEFI + BIOS) is preserved via xorriso replay.
#
# Two kinds:
#   INTERACTIVE=1  the ISO for people (devos-installer-amd64.iso). Asks for user, password,
#                  disk and optional encryption passphrase. No secrets inside.
#                  Default profiles: core,containers,desktop,everyday.
#   default        unattended CI TEST ISO (devos-autoinstall-test-amd64.iso). WIPES the disk
#                  without asking — never distribute it. FDE=1 for the encrypted variant.
#                  Random password + LUKS passphrase per build, saved to $out/test-credentials.
set -euo pipefail

here="$(cd "$(dirname "$0")/.." && pwd)"
cd "$here"
out="image/out"
mkdir -p "$out"

ISO_URL="https://releases.ubuntu.com/26.04/ubuntu-26.04-live-server-amd64.iso"
ISO_SUMS="https://releases.ubuntu.com/26.04/SHA256SUMS"
src="$out/ubuntu-live-server.iso"

echo "== [1/5] download official live-server ISO =="
curl -fL --retry 3 "$ISO_SUMS" -o "$out/SHA256SUMS"
want="$(grep -E 'live-server-amd64.iso' "$out/SHA256SUMS" | awk '{print $1}' | head -1)"
[ -n "$want" ] || { echo "ERROR: live-server ISO not in SHA256SUMS"; exit 1; }
# Reuse an already-downloaded ISO only if it still matches the official checksum.
if [ -f "$src" ] && echo "${want}  ${src}" | sha256sum -c --status -; then
  echo "   reusing verified $src"
else
  curl -fL --retry 3 "$ISO_URL" -o "$src"
fi

echo "== [2/5] verify ISO checksum =="
echo "${want}  ${src}" | sha256sum -c -

echo "== [3/5] build autoinstall seed + source tarball =="
rm -rf "$out/nocloud"; mkdir -p "$out/nocloud"
if [ "${INTERACTIVE:-0}" = "1" ]; then
  echo "   INTERACTIVE: user ISO — the installer asks for account, disk and encryption"
  PROFILES="${1:-core,containers,desktop,everyday}"
  iso_name="devos-installer-amd64.iso"
  sed -e "s|__PROFILES__|${PROFILES//,/ }|g" \
    image/autoinstall/user-data-interactive > "$out/nocloud/user-data"
else
  PROFILES="${1:-core}"
  iso_name="devos-autoinstall-test-amd64.iso"
  if [ "${FDE:-0}" = "1" ]; then
    echo "   TEST ISO, FDE: unattended LUKS-encrypted install (wipes the disk)"
    src_ud="image/autoinstall/user-data-fde"
  else
    echo "   TEST ISO: unattended install (wipes the disk)"
    src_ud="image/autoinstall/user-data"
  fi
  # Random per build: nothing guessable from this repository ends up in an install.
  test_pw="$(openssl rand -hex 12)"
  luks="${LUKS_PASSPHRASE:-$(openssl rand -hex 16)}"
  ( umask 077; printf 'user=devos\npassword=%s\nluks=%s\n' "$test_pw" "$luks" > "$out/test-credentials" )
  pwhash="$(openssl passwd -6 "$test_pw")"
  sed -e "s|__PROFILES__|${PROFILES//,/ }|g" \
      -e "s|__PWHASH__|${pwhash//|/\\|}|g" \
      -e "s|__LUKSPASS__|${luks}|g" \
      "$src_ud" > "$out/nocloud/user-data"
fi
grep -q '__[A-Z]*__' "$out/nocloud/user-data" && { echo "ERROR: unfilled placeholder in user-data"; exit 1; }
: > "$out/nocloud/meta-data"
git -c safe.directory="$PWD" describe --tags --always > .devos-version 2>/dev/null || rm -f .devos-version  # read by devos-update
tar czf "$out/devos-src.tar.gz" --exclude=.git --exclude='image/out' .

echo "== [4/5] patch grub.cfg to enable autoinstall =="
rm -f "$out/grub.cfg"
xorriso -osirrox on -indev "$src" -extract /boot/grub/grub.cfg "$out/grub.cfg"
# Append autoinstall params to each kernel line and shorten the menu timeout.
sed -i -E 's#(linux\s+/casper/vmlinuz[^\n]*)#\1 autoinstall ds=nocloud\\;s=/cdrom/nocloud/#' "$out/grub.cfg"
sed -i -E 's/set timeout=[0-9]+/set timeout=1/' "$out/grub.cfg"

echo "== [5/5] repack ISO (boot preserved) =="
iso="$out/$iso_name"
rm -f "$iso"
xorriso -indev "$src" -outdev "$iso" \
  -boot_image any replay \
  -map "$out/grub.cfg" /boot/grub/grub.cfg \
  -map "$out/nocloud" /nocloud \
  -map "$out/devos-src.tar.gz" /devos-src.tar.gz \
  -end
( cd "$out" && sha256sum "$(basename "$iso")" | tee "$(basename "$iso").sha256" )
echo "built: $iso"
