#!/usr/bin/env bash
set -euo pipefail

echo "== Mirrorwall Local Baseline Report =="
echo
echo "Generated at: $(date +"%Y-%m-%dT%H:%M:%S%z")"
echo "Host: $(hostname)"
echo

echo "== Status =="
./bin/mirrorwall status

echo
echo "== Risk Summary =="
./bin/mirrorwall risk:summary

echo
echo "== Canary Status =="
./bin/mirrorwall canary:status

echo
echo "== Overlay Check =="
./bin/mirrorwall canary:overlay:check

echo
echo "== Allowlist Expiry =="
./bin/mirrorwall allowlist:expired

echo
echo "== Exposure Classification =="
./bin/mirrorwall exposure:classify
