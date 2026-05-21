#!/usr/bin/env bash
set -euo pipefail

health_json="$(./bin/mirrorwall baseline:health-json)"

health="$(printf '%s\n' "$health_json" | python3 -c 'import json,sys; print(json.load(sys.stdin).get("health", "unknown"))')"
risk_score="$(printf '%s\n' "$health_json" | python3 -c 'import json,sys; print(json.load(sys.stdin).get("risk_score", 999))')"
review_items="$(printf '%s\n' "$health_json" | python3 -c 'import json,sys; print(json.load(sys.stdin).get("review_items", 999))')"

echo "== Mirrorwall Baseline Health Gate =="
echo
echo "Health: $health"
echo "Risk score: $risk_score"
echo "Review items: $review_items"
echo

if [ "$health" != "clean" ]; then
  echo "Baseline health gate failed."
  ./bin/mirrorwall baseline:health
  exit 1
fi

echo "Baseline health gate passed."
