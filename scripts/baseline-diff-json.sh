#!/usr/bin/env bash
set -euo pipefail

baseline_dir="baselines"

if [ ! -d "$baseline_dir" ]; then
  echo '{"error":"No baseline directory found.","next_action":"Run ./bin/mirrorwall baseline:save-json"}'
  exit 0
fi

latest_two="$(find "$baseline_dir" -type f -name 'local-baseline-*.json' | sort | tail -n 2)"
count="$(echo "$latest_two" | sed '/^$/d' | wc -l | tr -d ' ')"

if [ "$count" -lt 2 ]; then
  echo '{"error":"Need at least two JSON baselines to diff.","next_action":"Run ./bin/mirrorwall baseline:save-json twice"}'
  exit 0
fi

old="$(echo "$latest_two" | sed -n '1p')"
new="$(echo "$latest_two" | sed -n '2p')"

python3 - "$old" "$new" <<'PY'
import json
import sys
from pathlib import Path

old_path = Path(sys.argv[1])
new_path = Path(sys.argv[2])

old = json.loads(old_path.read_text())
new = json.loads(new_path.read_text())

def get(d, path, default=None):
    cur = d
    for key in path:
        if not isinstance(cur, dict):
            return default
        cur = cur.get(key, default)
    return cur

fields = [
    ("risk_score", ["risk", "score"]),
    ("risk_level", ["risk", "level"]),
    ("exposure_high", ["exposure", "summary", "high"]),
    ("exposure_review", ["exposure", "summary", "review"]),
    ("exposure_allowed", ["exposure", "summary", "allowed"]),
    ("unreviewed_high", ["exposure", "summary", "unreviewed_high"]),
    ("unreviewed_review", ["exposure", "summary", "unreviewed_review"]),
    ("canaries_armed", ["canary_status", "summary", "armed"]),
    ("overlay_placeholders", ["canary_status", "summary", "overlay_placeholders"]),
    ("allowlist_expired", ["allowlist_expiry", "summary", "expired"]),
    ("allowlist_expiring_soon", ["allowlist_expiry", "summary", "expiring_soon"]),
]

changes = []

for label, path in fields:
    old_value = get(old, path)
    new_value = get(new, path)
    if old_value != new_value:
        changes.append({
            "field": label,
            "old": old_value,
            "new": new_value
        })

payload = {
    "old_baseline": str(old_path),
    "new_baseline": str(new_path),
    "old_generated_at": old.get("generated_at"),
    "new_generated_at": new.get("generated_at"),
    "change_count": len(changes),
    "changes": changes
}

print(json.dumps(payload, indent=2))
PY
