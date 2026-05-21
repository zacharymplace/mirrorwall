#!/usr/bin/env bash
set -euo pipefail

python3 - <<'PY'
import json
import subprocess
from datetime import datetime
from pathlib import Path

def run_json(cmd):
    try:
        out = subprocess.check_output(cmd, stderr=subprocess.DEVNULL, text=True)
        return json.loads(out)
    except Exception as exc:
        return {"error": str(exc), "command": cmd}

def run_text(cmd):
    try:
        return subprocess.check_output(cmd, stderr=subprocess.DEVNULL, text=True)
    except Exception as exc:
        return f"ERROR: {exc}"

payload = {
    "generated_at": datetime.now().astimezone().isoformat(timespec="seconds"),
    "host": run_text(["hostname"]).strip(),
    "status": run_json(["./bin/mirrorwall", "status", "--json"]),
    "risk": run_json(["./bin/mirrorwall", "risk"]),
    "risk_explain": run_json(["./bin/mirrorwall", "risk:explain"]),
    "canary_status": run_json(["./bin/mirrorwall", "canary:status"]),
    "canary_overlay_check": run_json(["./bin/mirrorwall", "canary:overlay:check"]),
    "allowlist_expiry": run_json(["./bin/mirrorwall", "allowlist:expired"]),
    "exposure": run_json(["./bin/mirrorwall", "exposure:json"]),
}

print(json.dumps(payload, indent=2))
PY
