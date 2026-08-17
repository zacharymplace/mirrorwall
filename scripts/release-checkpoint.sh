#!/usr/bin/env bash
set -euo pipefail

echo "== Mirrorwall Release Checkpoint =="
echo

echo "== 1. Validate repo structure =="
./bin/mirrorwall validate

echo
echo "== 2. Status JSON parse =="
./bin/mirrorwall status --json | python3 -m json.tool >/dev/null
echo "Status JSON is valid."

echo
echo "== 3. Exposure JSON parse =="
./bin/mirrorwall exposure:json | python3 -m json.tool >/dev/null
echo "Exposure JSON is valid."

echo
echo "== 4. Risk explain JSON parse =="
./bin/mirrorwall risk:explain | python3 -m json.tool >/dev/null
echo "Risk explanation JSON is valid."

echo
echo "== 4b. Allowlist expiry JSON parse =="
./bin/mirrorwall allowlist:expired | python3 -m json.tool >/dev/null
echo "Allowlist expiry JSON is valid."

echo
echo "== 4c. Canary status JSON parse =="
./bin/mirrorwall canary:status | python3 -m json.tool >/dev/null
echo "Canary status JSON is valid."

echo
echo "== 4d. Canary overlay check JSON parse =="
./bin/mirrorwall canary:overlay:check | python3 -m json.tool >/dev/null
echo "Canary overlay check JSON is valid."

echo
echo "== 4e. Baseline JSON parse =="
./bin/mirrorwall baseline:json | python3 -m json.tool >/dev/null
echo "Baseline JSON is valid."

echo
echo "== 4f. Baseline diff JSON parse =="
./bin/mirrorwall baseline:save-json >/dev/null
./bin/mirrorwall baseline:save-json >/dev/null
./bin/mirrorwall baseline:diff-json | python3 -m json.tool >/dev/null
echo "Baseline diff JSON is valid."

echo
echo "== 4g. Service decoy status JSON parse =="
./bin/mirrorwall service-decoy:status | python3 -m json.tool >/dev/null
echo "Service decoy status JSON is valid."

echo
echo "== 5. Risk summary =="
./bin/mirrorwall risk:summary

echo
echo "== 5b. Risk gate =="
./bin/mirrorwall risk:gate 25

echo
echo "== 6. Git status =="
git status --short

echo
echo "== Release checkpoint completed =="
