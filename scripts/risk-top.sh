#!/usr/bin/env bash
set -euo pipefail

tmp_json="$(mktemp)"
trap 'rm -f "$tmp_json"' EXIT

./bin/mirrorwall risk:explain > "$tmp_json"

python3 - "$tmp_json" <<'PY'
import json
import sys
from pathlib import Path

data = json.loads(Path(sys.argv[1]).read_text())
items = data.get("review_order", [])

if not items:
    print("No immediate review items found.")
    raise SystemExit(0)

top = items[0]
evidence = top.get("evidence", {})
primary = evidence.get("primary", "")

print("== Mirrorwall Top Risk Action ==")
print()
print(f"Priority: {top.get('priority')}")
print(f"Category: {top.get('category')}")
print(f"Title: {top.get('title')}")
print(f"Evidence: {primary}")
print(f"Action: {top.get('recommended_action')}")
PY
