#!/usr/bin/env bash
set -euo pipefail

max_score="${1:-25}"

risk_json="$(./bin/mirrorwall risk)"
score="$(printf '%s\n' "$risk_json" | python3 -c 'import json,sys; print(json.load(sys.stdin).get("score", 999))')"
level="$(printf '%s\n' "$risk_json" | python3 -c 'import json,sys; print(json.load(sys.stdin).get("level", "unknown"))')"

echo "== Mirrorwall Risk Gate =="
echo
echo "Risk score: $score ($level)"
echo "Max allowed: $max_score"
echo

if [ "$score" -gt "$max_score" ]; then
  echo "Risk gate failed."
  ./bin/mirrorwall risk:summary
  exit 1
fi

echo "Risk gate passed."
