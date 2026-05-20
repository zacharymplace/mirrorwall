#!/usr/bin/env bash
set -euo pipefail

if command -v lsof >/dev/null 2>&1; then
  lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null | python3 -c '
import json
import re
import sys

rows = []
for i, line in enumerate(sys.stdin):
    line = line.rstrip("\n")
    if i == 0 or not line.strip():
        continue

    risk = "LOW"
    reason = "local or expected listener"

    if "TCP *:" in line or "TCP [::]:" in line or "0.0.0.0:" in line:
        risk = "REVIEW"
        reason = "wildcard listener"

    if re.search(r":(22|5000|5678|7000|9090|9443)\s", line) or re.search(r"\*:(22|5000|5678|7000|9090|9443)\s", line):
        if risk == "REVIEW":
            risk = "HIGH"
            reason = "sensitive wildcard listener"
        else:
            risk = "REVIEW"
            reason = "sensitive service port"

    if "127.0.0.1:" in line:
        risk = "LOW"
        reason = "loopback-only listener"

    rows.append({
        "risk": risk,
        "reason": reason,
        "raw": line
    })

summary = {
    "high": sum(1 for r in rows if r["risk"] == "HIGH"),
    "review": sum(1 for r in rows if r["risk"] == "REVIEW"),
    "low": sum(1 for r in rows if r["risk"] == "LOW"),
    "total": len(rows)
}

print(json.dumps({
    "summary": summary,
    "findings": rows
}, indent=2))
'
elif command -v ss >/dev/null 2>&1; then
  ss -tulpen 2>/dev/null | python3 -c '
import json
import re
import sys

rows = []
for i, line in enumerate(sys.stdin):
    line = line.rstrip("\n")
    if i == 0 or not line.strip():
        continue

    risk = "LOW"
    reason = "local or expected listener"

    if "*:" in line or "[::]:" in line or "0.0.0.0:" in line:
        risk = "REVIEW"
        reason = "wildcard listener"

    if re.search(r":(22|5000|5678|7000|9090|9443)\b", line):
        if risk == "REVIEW":
            risk = "HIGH"
            reason = "sensitive wildcard listener"
        else:
            risk = "REVIEW"
            reason = "sensitive service port"

    if "127.0.0.1:" in line:
        risk = "LOW"
        reason = "loopback-only listener"

    rows.append({
        "risk": risk,
        "reason": reason,
        "raw": line
    })

summary = {
    "high": sum(1 for r in rows if r["risk"] == "HIGH"),
    "review": sum(1 for r in rows if r["risk"] == "REVIEW"),
    "low": sum(1 for r in rows if r["risk"] == "LOW"),
    "total": len(rows)
}

print(json.dumps({
    "summary": summary,
    "findings": rows
}, indent=2))
'
else
  printf '{"summary":{"high":0,"review":0,"low":0,"total":0},"findings":[],"note":"No lsof or ss found."}\n'
fi
