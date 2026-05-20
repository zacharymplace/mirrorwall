#!/usr/bin/env bash
set -euo pipefail

log_file="incidents/review-log.md"
archive_dir="incidents/archive"

echo "== Mirrorwall Review Clear =="
echo

if [ ! -f "$log_file" ]; then
  echo "No review log found."
  exit 0
fi

mkdir -p "$archive_dir"

stamp="$(date +"%Y%m%d-%H%M%S")"
archive_file="$archive_dir/review-log-$stamp.md"

mv "$log_file" "$archive_file"

cat > "$log_file" <<'LOG'
# Mirrorwall Review Log

LOG

echo "Archived previous review log:"
echo "$archive_file"
echo
echo "Started fresh review log:"
echo "$log_file"
