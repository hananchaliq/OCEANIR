#!/usr/bin/env python3
"""Bump OCEANIR marketing version and build number across project.yml and apps.json."""

import datetime
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def main() -> int:
    if len(sys.argv) < 3:
        print("Usage: python scripts/bump_version.py <version> <build_number> [release_notes]")
        return 1
    version = sys.argv[1]
    build = sys.argv[2]
    notes = sys.argv[3] if len(sys.argv) > 3 else f"OCEANIR v{version} update."

    proj = ROOT / "project.yml"
    text = proj.read_text(encoding="utf-8")
    text = re.sub(r'MARKETING_VERSION: "[^"]+"', f'MARKETING_VERSION: "{version}"', text)
    text = re.sub(r'CURRENT_PROJECT_VERSION: "[^"]+"', f'CURRENT_PROJECT_VERSION: "{build}"', text)
    proj.write_text(text, encoding="utf-8")

    apps_path = ROOT / "apps.json"
    apps = json.loads(apps_path.read_text(encoding="utf-8"))
    now_iso = datetime.datetime.now(datetime.timezone(datetime.timedelta(hours=7))).isoformat(timespec="seconds")
    apps["apps"][0]["versions"].insert(0, {
        "version": version,
        "buildVersion": build,
        "date": now_iso,
        "localizedDescription": notes,
        "downloadURL": f"https://github.com/OWNER/OCEANIR/releases/download/v{version}/Oceanir-unsigned.ipa",
        "size": 18000000,
        "minOSVersion": "17.0"
    })
    apps_path.write_text(json.dumps(apps, indent=2) + "\n", encoding="utf-8")
    print(f"Bumped OCEANIR to v{version} (build {build}).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
