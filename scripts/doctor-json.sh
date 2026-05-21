#!/usr/bin/env bash
set -euo pipefail

python3 - <<'PY'
import json
import subprocess
from datetime import datetime

def run_json(cmd):
    return json.loads(subprocess.check_output(cmd, text=True, stderr=subprocess.DEVNULL))

def run_ok(cmd):
    result = subprocess.run(cmd, text=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    return {
        "command": " ".join(cmd),
        "passed": result.returncode == 0,
        "returncode": result.returncode,
    }

health = run_json(["./bin/mirrorwall", "baseline:health-json"])
validate = run_ok(["./bin/mirrorwall", "validate"])
risk_gate = run_ok(["./bin/mirrorwall", "risk:gate", "25"])
release_checkpoint = run_ok(["./bin/mirrorwall", "release:checkpoint"])

passed = (
    validate["passed"]
    and health.get("health") == "clean"
    and risk_gate["passed"]
    and release_checkpoint["passed"]
)

payload = {
    "generated_at": datetime.now().astimezone().isoformat(timespec="seconds"),
    "passed": passed,
    "health": health,
    "checks": {
        "validate": validate,
        "risk_gate": risk_gate,
        "release_checkpoint": release_checkpoint,
    },
}

print(json.dumps(payload, indent=2))
PY
