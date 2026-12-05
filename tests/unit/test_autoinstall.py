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

    def test_desktop_user_iso_shows_every_screen_and_has_no_secret(self):
        ud = code(AUTO / "desktop-user.yaml")
        self.assertIn('- "*"', ud)
        for forbidden in ("password:", "__PWHASH__", "ttyS0", "identity:", "storage:"):
            self.assertNotIn(forbidden, ud)
        self.assertIn("devos-late.sh", ud)

    def test_desktop_ci_uses_shared_script_and_no_fixed_password(self):
        ci = read(AUTO / "desktop-ci.yaml")
        self.assertIn("devos-late.sh", ci)
        self.assertIn('password: "__PWHASH__"', ci)
        self.assertNotIn("openssl passwd -6 devos", read(ROOT / "image" / "build-desktop-iso.sh"))

    def test_shared_script_installs_welcome_on_desktops(self):
        late = read(AUTO / "devos-late.sh")
        self.assertIn("devos-welcome", late)
        for f in ("devos-welcome", "devos-welcome.desktop", "devos-welcome-autostart.desktop"):
            self.assertTrue((ROOT / "image" / "desktop" / f).is_file(), f)

    def test_shared_script_hardens_and_installs_cli(self):
        late = read(AUTO / "devos-late.sh")
        self.assertIn("playbooks/harden.yml", late)
        # Ansible aborts in the installer chroot without a UTF-8 locale (seen in CI).
        self.assertIn("LC_ALL=C.UTF-8", late)
        self.assertIn("/usr/local/bin/devos", late)


class SelfUpdate(unittest.TestCase):
    UPD = ROOT / "image" / "update"

    def test_installed_systems_get_the_weekly_updater(self):
        late = code(AUTO / "devos-late.sh")
        self.assertIn("/usr/local/sbin/devos-update", late)
        self.assertIn("systemctl enable devos-update.timer", late)
        self.assertIn("/var/lib/devos/profiles", late)
        self.assertIn("OnCalendar=weekly", read(self.UPD / "devos-update.timer"))

    def test_updater_installs_only_tarballs_signed_by_this_repos_release_workflow(self):
        upd = code(self.UPD / "devos-update")
        self.assertIn("cosign verify-blob", upd)
        self.assertIn("/.github/workflows/build-image.yml@refs/tags/$tag", upd)
        self.assertIn("--certificate-oidc-issuer https://token.actions.githubusercontent.com", upd)
        # verify must come before anything is extracted or swapped into /opt/devos
        self.assertLess(upd.index("cosign verify-blob"), upd.index("tar xzf"))
        self.assertIn("rolling back", upd)

    def test_updater_avoids_the_rate_limited_github_api(self):
        self.assertNotIn("api.github.com", code(self.UPD / "devos-update"))

    def test_releases_publish_the_signed_source_tarball(self):
        wf = read(ROOT / ".github" / "workflows" / "build-image.yml")
        self.assertIn('gh release upload "$ver" "$src" "${src}.sig" "${src}.pem"', wf)


class EverydayDesktop(unittest.TestCase):
    def test_welcome_offers_the_windows_switcher_extras(self):
        w = code(ROOT / "image" / "desktop" / "devos-welcome")
        for key, proof in (("winfiles", "import_windows_files"), ("indic", "add_input_sources"),
                           ("winapps", "com.usebottles.bottles"), ("heroic", "com.heroicgameslauncher.hgl")):
            self.assertIn(key, w)
            self.assertIn(proof, w)
        self.assertIn("gnome-extensions enable gsconnect@andyholmes.github.io", w)
        # one tick installs the DevOps toolchain through the verifying engine
        self.assertIn("for p in containers kubernetes infra cloud dev secops ops", w)
        self.assertIn("pipefail", w)

    def test_windows_import_is_read_only_and_never_overwrites(self):
        w = code(ROOT / "image" / "desktop" / "devos-welcome")
        self.assertIn("--options ro", w)
        self.assertIn("cp -rn", w)

    def test_indian_language_typing_is_preinstalled(self):
        import json
        names = {t["name"] for t in json.loads(read(ROOT / "profiles" / "definitions" / "everyday.json"))["tools"]}
        self.assertTrue({"ibus-avro", "ibus-m17n", "fonts-noto-core"} <= names)

    def test_automatic_restore_points_are_installed_with_a_space_guard(self):
        late = code(AUTO / "devos-late.sh")
        self.assertIn("/etc/cron.d/devos-snapshot", late)
        snap = code(ROOT / "image" / "desktop" / "devos-snapshot")
        self.assertIn('"/home/**"', snap)
        self.assertIn('free_gb" -ge', snap)
        self.assertIn("timeshift --check --scripted", snap)


class LockFreshness(unittest.TestCase):
    def test_flags_superseded_pins_only(self):
        import importlib.util
        spec = importlib.util.spec_from_file_location("clf", ROOT / "tools" / "check-lock-freshness.py")
        clf = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(clf)
        lock = {"tools": [
            {"name": "git", "source": "apt", "version": "1"},
            {"name": "curl", "source": "apt", "version": "2"},
            {"name": "helm", "source": "binary", "version": "x"},
        ]}
        now = {"git": "1", "curl": "3"}
        self.assertEqual(clf.stale_pins(lock, now.get), [("curl", "2", "3")])


if __name__ == "__main__":
    unittest.main()
