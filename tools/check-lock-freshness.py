#!/usr/bin/env python3
"""Report apt pins in locks/*.lock.json that Ubuntu has since superseded.

Each pin should be the version Ubuntu currently ships in -updates/-security for the base
series. When a security update lands, the pin goes stale: installs fall back to "latest"
(drift) or, worse, keep an unpatched version. Exit 1 when any pin is stale, printing the
replacement so a maintainer can bump the lockfile.

usage: check-lock-freshness.py [series]   (default: resolute = Ubuntu 26.04)
"""
import json
import sys
import urllib.parse
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
API = "https://api.launchpad.net/1.0/ubuntu/+archive/primary"
POCKET_ORDER = ("Updates", "Security", "Release")  # first one present is what apt installs


def current_version(name: str, series: str) -> str | None:
    q = urllib.parse.urlencode({
        "ws.op": "getPublishedBinaries", "binary_name": name, "exact_match": "true",
        "distro_arch_series": f"https://api.launchpad.net/1.0/ubuntu/{series}/amd64",
        "status": "Published",
    })
    with urllib.request.urlopen(f"{API}?{q}", timeout=60) as r:
        entries = json.load(r)["entries"]
    by_pocket = {e["pocket"]: e["binary_package_version"] for e in entries}
    return next((by_pocket[p] for p in POCKET_ORDER if p in by_pocket), None)


def stale_pins(lock: dict, lookup) -> list[tuple[str, str, str | None]]:
    out = []
    for t in lock.get("tools", []):
        if t.get("source") != "apt":
            continue
        now = lookup(t["name"])
        if now != t["version"]:
            out.append((t["name"], t["version"], now))
    return out


def main() -> int:
    series = sys.argv[1] if len(sys.argv) > 1 else "resolute"
    bad = 0
    for p in sorted((ROOT / "locks").glob("*.lock.json")):
        for name, pinned, now in stale_pins(json.loads(p.read_text()), lambda n: current_version(n, series)):
            print(f"STALE {p.name}: {name} pinned {pinned}, Ubuntu now ships {now or 'nothing (removed?)'}")
            bad += 1
    print(f"{bad} stale pin(s)" if bad else "all lockfile pins current")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
