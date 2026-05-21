#!/usr/bin/env bash
set -euo pipefail

run_id="${1:-}"

if [ -z "$run_id" ]; then
  run_id="$(gh run list --workflow "Mirrorwall Release Check" --limit 1 --json databaseId --jq '.[0].databaseId')"
fi

work_dir="/tmp/mirrorwall-artifacts-$run_id"

rm -rf "$work_dir"
mkdir -p "$work_dir"

echo "== Mirrorwall CI Artifact Check =="
echo "Run ID: $run_id"
echo

echo "== Download artifacts =="
gh run download "$run_id" --dir "$work_dir"

artifact_dir="$work_dir/mirrorwall-release-check"

echo
echo "== Artifact files =="
find "$work_dir" -type f -maxdepth 3 -print

echo
echo "== Validate JSON artifacts =="
python3 -m json.tool "$artifact_dir/mirrorwall-baseline.json" >/dev/null
python3 -m json.tool "$artifact_dir/mirrorwall-health.json" >/dev/null
python3 -m json.tool "$artifact_dir/mirrorwall-risk-gate.json" >/dev/null

echo "Artifact JSON files are valid."
