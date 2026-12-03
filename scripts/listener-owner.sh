#!/usr/bin/env bash
set -euo pipefail

PORT="${1:-}"

if [ -z "$PORT" ]; then
  echo "Usage: ./bin/mirrorwall listener:owner <port>"
  exit 1
fi

echo "== Mirrorwall Listener Owner =="
echo "Port: $PORT"
echo

# Includes listeners owned by other users, and finds tools outside a minimal PATH.
export PATH="$PATH:/usr/sbin:/sbin"

echo "== All listeners on this port =="
python3 ./scripts/collect-listeners.py | python3 -c '
import json, sys
found = [x for x in json.load(sys.stdin)["listeners"] if str(x["port"]) == sys.argv[1]]
for x in found:
    print(x["process"], "pid=" + x["pid"], x["bind"], "source=" + x["source"])
if not found:
    print("None found.")
' "$PORT"
echo

echo "== lsof (your own processes only) =="
lsof -nP -iTCP:"$PORT" -sTCP:LISTEN || true

echo
echo "== Process detail =="
pids="$(lsof -nP -iTCP:"$PORT" -sTCP:LISTEN -t 2>/dev/null | sort -u || true)"

if [ -z "$pids" ]; then
  echo "No process of yours is listening on port $PORT."
  exit 0
fi

for pid in $pids; do
  echo
  echo "-- PID $pid --"
  ps -p "$pid" -o pid,ppid,user,comm,args || true

  echo
  echo "Open files summary:"
  lsof -p "$pid" 2>/dev/null | sed -n '1,25p' || true
done
