"""Regression guards for the installer security fixes (no YAML parser needed).

- No fixed, publicly known disk passphrase or account password anywhere in the build.
- The user ISO asks for account + disk (and so the encryption passphrase), holds no secret,
  and never touches a serial port (a real PC may have none).
- Every installer allows SSH by key only and runs the shared post-install script.
"""

import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
AUTO = ROOT / "image" / "autoinstall"


def read(p: Path) -> str:
    return p.read_text(encoding="utf-8")


def code(p: Path) -> str:
    """The file without full-line comments: what actually takes effect."""
    return "\n".join(l for l in read(p).splitlines() if not l.lstrip().startswith("#")) + "\n"


class InstallerSecurity(unittest.TestCase):
    def test_no_fixed_luks_passphrase_anywhere_in_build(self):
        for p in [*AUTO.iterdir(), ROOT / "image" / "build-installer-iso.sh",
                  ROOT / "image" / "boot-installer-test.sh"]:
            if p.is_file():
                self.assertNotIn("devos-luks-changeme", read(p), p.name)

    def test_build_has_no_fixed_account_password(self):
        self.assertNotIn("openssl passwd -6 devos", read(ROOT / "image" / "build-installer-iso.sh"))

    def test_user_iso_asks_for_account_and_disk(self):
        ud = read(AUTO / "user-data-interactive")
        self.assertIn("interactive-sections:", ud)
        for section in ("identity", "storage"):
            self.assertIn(f"    - {section}\n", ud)

    def test_user_iso_bakes_in_no_secret_and_no_serial(self):
        ud = code(AUTO / "user-data-interactive")
        for forbidden in ("password:", "__PWHASH__", "__LUKSPASS__", "ttyS0", "chage"):
            self.assertNotIn(forbidden, ud)
        self.assertNotIn("ttyS0", code(AUTO / "devos-late.sh"))

    def test_every_installer_is_key_only_ssh_and_uses_shared_script(self):
        for name in ("user-data", "user-data-fde", "user-data-interactive"):
            ud = read(AUTO / name)
            self.assertIn("allow-pw: false", ud, name)
            self.assertNotIn("allow-pw: true", ud, name)
            self.assertIn("devos-late.sh", ud, name)

    def test_shared_script_hardens_and_installs_cli(self):
        late = read(AUTO / "devos-late.sh")
        self.assertIn("playbooks/harden.yml", late)
        self.assertIn("/usr/local/bin/devos", late)


if __name__ == "__main__":
    unittest.main()
