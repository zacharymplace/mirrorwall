#!/usr/bin/env bash
set -euo pipefail

log_file="incidents/review-log.md"

echo "== Mirrorwall Review Log =="
echo "Path: $PWD/$log_file"
echo

if [ ! -f "$log_file" ]; then
  echo "No review log found yet."
  echo "Create one with: ./bin/mirrorwall review:log"
  exit 0
fi

echo "== Latest entry =="
awk '
  /^## / {
    if (seen) {
      exit
    }
    seen = 1
  }
  seen {
    print
  }
' < <(tac "$log_file" 2>/dev/null || tail -r "$log_file") | tac 2>/dev/null || tail -n 20 "$log_file"
