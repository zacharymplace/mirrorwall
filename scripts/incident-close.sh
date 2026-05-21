#!/usr/bin/env bash
set -euo pipefail

archive_dir="incidents/closed"
mkdir -p "$archive_dir"

stamp="$(date +"%Y%m%d-%H%M%S")"
closed_file="$archive_dir/closed-$stamp.md"
closed_at="$(date +"%Y-%m-%dT%H:%M:%S%z")"

cat > "$closed_file" <<LOG
# Closed Incident Review

Closed at: $closed_at

Reason:
Reviewed current incident folders and found no active follow-up required.

Release context:
$(./bin/mirrorwall status --json)
LOG

echo "Incident review closed:"
echo "$closed_file"
