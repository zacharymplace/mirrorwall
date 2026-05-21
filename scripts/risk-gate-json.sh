#!/usr/bin/env bash
set -euo pipefail

max_score="${1:-25}"

python3 - "$max_score" <<'PY'
import json
import subprocess
import sys

max_score = int(sys.argv[1])

risk = json.loads(subprocess.check_output(["./bin/mirrorwall", "risk"], text=True))
score = int(risk.get("score", 999))
level = risk.get("level", "unknown")
passed = score <= max_score

payload = {
    "passed": passed,
    "score": score,
    "level": level,
    "max_score": max_score,
    "risk": risk
}

print(json.dumps(payload, indent=2))

if not passed:
    raise SystemExit(1)
PY
