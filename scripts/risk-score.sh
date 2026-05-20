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

def count_canary_placeholders():
    count = 0
    for path in [Path("deception/honey-files/prod_backup_access.env"), Path("deception/honey-files/id_rsa_prod_backup")]:
        if path.exists() and "CANARY_TOKEN_PLACEHOLDER" in path.read_text(errors="ignore"):
            count += 1
    return count

def count_recent_incidents():
    root = Path("incidents")
    return sum(1 for p in root.iterdir() if p.is_dir()) if root.exists() else 0

summary = run_json(["./bin/mirrorwall", "exposure:json"]).get("summary", {})
high = int(summary.get("high", 0))
review = int(summary.get("review", 0))
allowed = int(summary.get("allowed", 0))
unreviewed_high = int(summary.get("unreviewed_high", high))
unreviewed_review = int(summary.get("unreviewed_review", review))
placeholders = count_canary_placeholders()
incidents = count_recent_incidents()

score = min(unreviewed_high * 25 + unreviewed_review * 10 + placeholders * 5 + min(incidents * 10, 30), 100)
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
        "canary_placeholders": placeholders,
        "recent_incidents": incidents
    }
}, indent=2))
PY
