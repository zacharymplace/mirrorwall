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

summary = {
    "latest_tag": latest_tag,
    "risk_score": risk.get("score"),
    "risk_level": risk.get("level"),
    "review_items": explain.get("review_item_count"),
    "canaries_armed": canary.get("summary", {}).get("armed", 0),
    "canaries_total": canary.get("summary", {}).get("total", 0),
    "overlay_placeholders": overlay.get("summary", {}).get("placeholders", 0),
    "overlay_permission_issues": overlay.get("summary", {}).get("bad_permissions", 0),
    "overlay_git_tracked": overlay.get("summary", {}).get("git_tracked", 0),
    "expired_allowlists": allowlist.get("summary", {}).get("expired", 0),
    "expiring_soon_allowlists": allowlist.get("summary", {}).get("expiring_soon", 0),
}

summary["health"] = "clean" if summary["risk_score"] == 0 and summary["review_items"] == 0 else "review_required"

print(json.dumps(summary, indent=2))
PY
