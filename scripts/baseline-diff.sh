#!/usr/bin/env bash
set -euo pipefail

baseline_dir="baselines"

if [ ! -d "$baseline_dir" ]; then
  echo "No baseline directory found."
  echo "Create baselines with: ./bin/mirrorwall baseline:save-json"
  exit 0
fi

latest_two="$(find "$baseline_dir" -type f -name 'local-baseline-*.json' | sort | tail -n 2)"

count="$(echo "$latest_two" | sed '/^$/d' | wc -l | tr -d ' ')"

if [ "$count" -lt 2 ]; then
  echo "Need at least two JSON baselines to diff."
  echo "Create another with: ./bin/mirrorwall baseline:save-json"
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

print("== Mirrorwall Baseline Diff ==")
print()
print(f"Old: {old_path}")
print(f"New: {new_path}")
print()
print("Changes:")

changed = False
for label, path in fields:
    old_value = get(old, path)
    new_value = get(new, path)
    if old_value != new_value:
        changed = True
        print(f"- {label}: {old_value} -> {new_value}")

if not changed:
    print("- No tracked baseline summary changes detected.")
PY
