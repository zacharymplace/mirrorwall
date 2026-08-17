#!/usr/bin/env bash
set -euo pipefail

echo "== Mirrorwall Full Audit =="
echo

echo "== 1. Validate repo structure =="
./bin/mirrorwall validate

echo
echo "== 2. Validate JSON status =="
if command -v jq >/dev/null 2>&1; then
  ./bin/mirrorwall status --json | jq .
else
  python3 -m json.tool < <(./bin/mirrorwall status --json)
fi

echo
echo "== 3. Audit honey files =="
./bin/mirrorwall audit:files

echo
echo "== 4. Audit exposure =="
./bin/mirrorwall audit

echo
echo "== 5. Audit service decoys =="
./bin/mirrorwall service-decoy:status

echo
echo "== Full audit completed =="
