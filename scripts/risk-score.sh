#!/usr/bin/env bash
set -euo pipefail

python3 - <<'PY'
import json
import subprocess
from pathlib import Path

def run_json(cmd):
    try:
        out = subprocess.check_output(cmd, stderr=subprocess.DEVNULL, text=True)
        return json.loads(out)
    except Exception:
        return {}

def count_canary_placeholders():
    paths = [
        Path("deception/honey-files/prod_backup_access.env"),
        Path("deception/honey-files/id_rsa_prod_backup"),
    ]
    count = 0
    for path in paths:
        if path.exists() and "CANARY_TOKEN_PLACEHOLDER" in path.read_text(errors="ignore"):
            count += 1
    return count

def count_recent_incidents():
    incidents = Path("incidents")
    if not incidents.exists():
        return 0
    return sum(1 for p in incidents.iterdir() if p.is_dir())

exposure = run_json(["./bin/mirrorwall", "exposure:json"]).get("summary", {})
high = int(exposure.get("high", 0))
review = int(exposure.get("review", 0))
placeholders = count_canary_placeholders()
incidents = count_recent_incidents()

score = 0
score += high * 20
score += review * 8
score += placeholders * 5
score += min(incidents * 10, 30)
score = min(score, 100)

if score >= 75:
    level = "high"
elif score >= 40:
    level = "elevated"
elif score >= 15:
    level = "guarded"
else:
    level = "low"

payload = {
    "score": score,
    "level": level,
    "drivers": {
        "high_exposures": high,
        "review_exposures": review,
        "canary_placeholders": placeholders,
        "recent_incidents": incidents
    }
}

print(json.dumps(payload, indent=2))
PY
