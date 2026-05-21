#!/usr/bin/env bash
set -euo pipefail

out_dir="baselines"
mkdir -p "$out_dir"

stamp="$(date +"%Y%m%d-%H%M%S")"
out_file="$out_dir/local-baseline-$stamp.json"

./bin/mirrorwall baseline:json > "$out_file"

echo "JSON baseline saved:"
echo "$out_file"
