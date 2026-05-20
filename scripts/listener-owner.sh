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

echo "== lsof =="
lsof -nP -iTCP:"$PORT" -sTCP:LISTEN || true

echo
echo "== Process detail =="
pids="$(lsof -nP -iTCP:"$PORT" -sTCP:LISTEN -t 2>/dev/null | sort -u || true)"

if [ -z "$pids" ]; then
  echo "No listening process found for port $PORT."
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
