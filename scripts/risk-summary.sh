#!/usr/bin/env bash
set -euo pipefail

./bin/mirrorwall risk:explain | python3 -c '
import json
import sys

data = json.load(sys.stdin)
risk = data.get("risk", {})
items = data.get("review_order", [])

print("== Mirrorwall Risk Summary ==")
print()
print(f"Risk score: {risk.get(\"score\", 0)} ({risk.get(\"level\", \"unknown\")})")
print(f"Review items: {data.get(\"review_item_count\", len(items))}")
print()

if not items:
    print("No immediate review items found.")
    raise SystemExit(0)

print("Review queue:")
for item in items:
    evidence = item.get("evidence", {})
    primary = evidence.get("primary", "")
    count = evidence.get("listener_count", 0)

    suffix = f" ({count} linked listeners)" if count else ""
    print(f"{item.get(\"priority\")}. {item.get(\"title\")}{suffix}")
    print(f"   Category: {item.get(\"category\")}")
    print(f"   Evidence: {primary}")
    print(f"   Action: {item.get(\"recommended_action\")}")
    print()
'
