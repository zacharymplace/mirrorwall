#!/usr/bin/env bash
set -euo pipefail

baseline_dir="baselines"

echo "== Mirrorwall Latest Baseline =="

if [ ! -d "$baseline_dir" ]; then
  echo "No baseline directory found."
  echo "Create one with: ./bin/mirrorwall baseline:save"
  exit 0
fi

latest="$(find "$baseline_dir" -type f -name 'local-baseline-*.txt' | sort | tail -n 1)"

if [ -z "$latest" ]; then
  echo "No baseline reports found."
  echo "Create one with: ./bin/mirrorwall baseline:save"
  exit 0
fi

echo "Path: $PWD/$latest"
echo
cat "$latest"
