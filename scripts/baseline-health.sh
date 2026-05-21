#!/usr/bin/env bash
set -euo pipefail

python3 - <<'PY'
import json
import subprocess

def run_json(cmd):
    return json.loads(subprocess.check_output(cmd, text=True))

def run_text(cmd):
    return subprocess.check_output(cmd, text=True).strip()

risk = run_json(["./bin/mirrorwall", "risk"])
explain = run_json(["./bin/mirrorwall", "risk:explain"])
canary = run_json(["./bin/mirrorwall", "canary:status"])
overlay = run_json(["./bin/mirrorwall", "canary:overlay:check"])
allowlist = run_json(["./bin/mirrorwall", "allowlist:expired"])

try:
    latest_tag = run_text(["git", "tag", "--list", "v*", "--sort=-v:refname"]).splitlines()[0]
except Exception:
    latest_tag = "none"

print("== Mirrorwall Baseline Health ==")
print()
print(f"Latest tag: {latest_tag}")
print(f"Risk score: {risk.get('score', 'unknown')} ({risk.get('level', 'unknown')})")
print(f"Review items: {explain.get('review_item_count', 'unknown')}")
print(f"Canaries armed: {canary.get('summary', {}).get('armed', 0)}/{canary.get('summary', {}).get('total', 0)}")
print(f"Overlay placeholders: {overlay.get('summary', {}).get('placeholders', 0)}")
print(f"Overlay permission issues: {overlay.get('summary', {}).get('bad_permissions', 0)}")
print(f"Overlay tracked by git: {overlay.get('summary', {}).get('git_tracked', 0)}")
print(f"Expired allowlists: {allowlist.get('summary', {}).get('expired', 0)}")
print(f"Expiring soon allowlists: {allowlist.get('summary', {}).get('expiring_soon', 0)}")
print()

if risk.get("score", 999) == 0 and explain.get("review_item_count", 999) == 0:
    print("Health: clean")
else:
    print("Health: review required")
PY
