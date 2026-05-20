#!/usr/bin/env bash
set -euo pipefail

echo "== Mirrorwall Exposure Classification =="
echo

if command -v lsof >/dev/null 2>&1; then
  LISTENERS="$(lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null || true)"
elif command -v ss >/dev/null 2>&1; then
  LISTENERS="$(ss -tulpen 2>/dev/null || true)"
else
  echo "No lsof or ss found."
  exit 0
fi

if [ -z "$LISTENERS" ]; then
  echo "No listening TCP services detected."
  exit 0
fi

echo "$LISTENERS" | awk '
NR == 1 {
  next
}

{
  line = $0
  risk = "LOW"
  reason = "local or expected listener"

  if (line ~ /TCP \*:/ || line ~ /TCP \[::\]:/ || line ~ /0\.0\.0\.0:/) {
    risk = "REVIEW"
    reason = "wildcard listener"
  }

  if (line ~ /:(22|5000|5678|7000|9090|9443)[[:space:]]|\*:(22|5000|5678|7000|9090|9443)[[:space:]]/) {
    if (risk == "REVIEW") {
      risk = "HIGH"
      reason = "sensitive wildcard listener"
    } else {
      risk = "REVIEW"
      reason = "sensitive service port"
    }
  }

  if (line ~ /127\.0\.0\.1:/) {
    risk = "LOW"
    reason = "loopback-only listener"
  }

  printf "[%s] %s\n      %s\n", risk, reason, line
}
'
