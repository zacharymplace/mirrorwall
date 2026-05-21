#!/usr/bin/env bash
set -euo pipefail

out_dir="baselines"
mkdir -p "$out_dir"

stamp="$(date +"%Y%m%d-%H%M%S")"
out_file="$out_dir/local-baseline-$stamp.txt"

./bin/mirrorwall baseline:local > "$out_file"

echo "Baseline saved:"
echo "$out_file"
