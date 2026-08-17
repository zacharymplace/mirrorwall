#!/usr/bin/env bash
set -euo pipefail

python3 - <<'PY'
import json, subprocess
from pathlib import Path

def run_json(cmd):
    try:
        return json.loads(subprocess.check_output(cmd, stderr=subprocess.DEVNULL, text=True))
    except Exception:
        return {}

def count_recent_incidents():
    root = Path("incidents")
    ignored = {"archive", "closed"}
    if not root.exists():
        return 0
    return sum(1 for p in root.iterdir() if p.is_dir() and p.name not in ignored)

summary = run_json(["./bin/mirrorwall", "exposure:json"]).get("summary", {})
canary = run_json(["./bin/mirrorwall", "canary:status"]).get("summary", {})
allowlist = run_json(["./bin/mirrorwall", "allowlist:expired"]).get("summary", {})

high = int(summary.get("high", 0))
review = int(summary.get("review", 0))
allowed = int(summary.get("allowed", 0))
unreviewed_high = int(summary.get("unreviewed_high", high))
unreviewed_review = int(summary.get("unreviewed_review", review))

total_canaries = int(canary.get("total", 0))
armed_canaries = int(canary.get("armed", 0))
unarmed_canaries = max(total_canaries - armed_canaries, 0)

expired_allowlist = int(allowlist.get("expired", 0))
expiring_soon_allowlist = int(allowlist.get("expiring_soon", 0))

incidents = count_recent_incidents()

score = min(
    unreviewed_high * 25
    + unreviewed_review * 10
    + unarmed_canaries * 5
    + expired_allowlist * 10
    + expiring_soon_allowlist * 3
    + min(incidents * 10, 30),
    100
)

level = "high" if score >= 75 else "elevated" if score >= 40 else "guarded" if score >= 15 else "low"

print(json.dumps({
    "score": score,
    "level": level,
    "drivers": {
        "high_exposures": high,
        "review_exposures": review,
        "allowed_exposures": allowed,
        "unreviewed_high_exposures": unreviewed_high,
        "unreviewed_review_exposures": unreviewed_review,
        "total_canaries": total_canaries,
        "armed_canaries": armed_canaries,
        "unarmed_canaries": unarmed_canaries,
        "expired_allowlist": expired_allowlist,
        "expiring_soon_allowlist": expiring_soon_allowlist,
        "recent_incidents": incidents
    }
}, indent=2))
PY
