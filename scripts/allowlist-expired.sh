#!/usr/bin/env bash
set -euo pipefail

python3 - <<'PY'
import json
import os
from datetime import date, datetime
from pathlib import Path

# The CI entries describe GitHub's hosted runner image, so they must never apply to a
# machine you operate, including a self-hosted runner.
def allowlist_paths():
    # The .mirrorwall.local file is gitignored: entries that describe only this machine.
    paths = [Path("inventory/allowed-listeners.yaml"), Path(".mirrorwall.local/allowed-listeners.yaml")]
    if os.environ.get("GITHUB_ACTIONS") == "true" and os.environ.get("RUNNER_ENVIRONMENT") == "github-hosted":
        paths.append(Path("inventory/allowed-listeners.ci.yaml"))
    return paths

today = date.today()

def load_allowlist():
    items = []

    for path in allowlist_paths():
        if not path.exists():
            continue

        current = None

        for raw in path.read_text().splitlines():
            s = raw.strip()
            if not s or s.startswith("#"):
                continue

            if s.startswith("- id:"):
                if current:
                    items.append(current)
                current = {"id": s.split(":", 1)[1].strip().strip('"')}
                continue

            if current and ":" in s:
                k, v = s.split(":", 1)
                current[k.strip()] = v.strip().strip('"')

        if current:
            items.append(current)

    return items

items = load_allowlist()
expired = []
expiring_soon = []
missing_expiry = []

for item in items:
    raw_expiry = item.get("expires")

    if not raw_expiry:
        missing_expiry.append(item)
        continue

    try:
        expiry = datetime.strptime(raw_expiry, "%Y-%m-%d").date()
    except ValueError:
        item["expiry_error"] = "invalid date format; expected YYYY-MM-DD"
        expired.append(item)
        continue

    days_remaining = (expiry - today).days
    item["days_remaining"] = days_remaining

    if days_remaining < 0:
        expired.append(item)
    elif days_remaining <= 14:
        expiring_soon.append(item)

payload = {
    "today": today.isoformat(),
    "summary": {
        "total_allowlisted": len(items),
        "expired": len(expired),
        "expiring_soon": len(expiring_soon),
        "missing_expiry": len(missing_expiry)
    },
    "expired": expired,
    "expiring_soon": expiring_soon,
    "missing_expiry": missing_expiry
}

print(json.dumps(payload, indent=2))
PY
