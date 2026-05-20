#!/usr/bin/env bash
set -euo pipefail

mkdir -p incidents

log_file="incidents/review-log.md"
tmp_json="$(mktemp)"
trap 'rm -f "$tmp_json"' EXIT

./bin/mirrorwall risk:explain > "$tmp_json"

python3 - "$tmp_json" "$log_file" <<'PY'
import json
import sys
from datetime import datetime
from pathlib import Path

data = json.loads(Path(sys.argv[1]).read_text())
log_path = Path(sys.argv[2])

risk = data.get("risk", {})
items = data.get("review_order", [])
top = items[0] if items else None

if not log_path.exists():
    log_path.write_text("# Mirrorwall Review Log\n\n")

timestamp = datetime.now().astimezone().isoformat(timespec="seconds")

entry = []
entry.append(f"## {timestamp}")
entry.append("")
entry.append(f"- Risk score: {risk.get('score', 0)} ({risk.get('level', 'unknown')})")
entry.append(f"- Review items: {data.get('review_item_count', len(items))}")

if top:
    evidence = top.get("evidence", {})
    entry.append(f"- Top category: {top.get('category')}")
    entry.append(f"- Top title: {top.get('title')}")
    entry.append(f"- Evidence: `{evidence.get('primary', '')}`")
    entry.append(f"- Recommended action: {top.get('recommended_action')}")
else:
    entry.append("- Top action: No immediate review items found.")

entry.append("")
entry.append("---")
entry.append("")

with log_path.open("a") as f:
    f.write("\n".join(entry))

print(f"Review log updated: {log_path}")
PY
