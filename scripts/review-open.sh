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

python3 - "$log_file" <<'PY'
import sys
from pathlib import Path

path = Path(sys.argv[1])
text = path.read_text()
lines = text.splitlines()

starts = [
    i for i, line in enumerate(lines)
    if line.startswith("## ") and not line.startswith("### ")
]

if not starts:
    print("No review entries found yet.")
    raise SystemExit(0)

start = starts[-1]
end = len(lines)

for i in range(start + 1, len(lines)):
    if lines[i].startswith("## ") and not lines[i].startswith("### "):
        end = i
        break

print("\n".join(lines[start:end]).strip())
PY
