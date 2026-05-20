#!/usr/bin/env bash
set -euo pipefail

INCIDENT_ID="${1:-MW-$(date +%Y%m%d-%H%M%S)}"
OUT_DIR="incidents/${INCIDENT_ID}"

mkdir -p "$OUT_DIR"

{
  echo "incident_id: ${INCIDENT_ID}"
  echo "captured_at: $(date -Is)"
  echo "host: $(hostname)"
} > "$OUT_DIR/incident.yaml"

ps aux > "$OUT_DIR/processes.txt" || true
netstat -tulpen > "$OUT_DIR/netstat.txt" 2>/dev/null || true
ss -tulpen > "$OUT_DIR/ss.txt" 2>/dev/null || true

if command -v docker >/dev/null 2>&1; then
  docker ps -a > "$OUT_DIR/docker-ps.txt" || true
  docker images > "$OUT_DIR/docker-images.txt" || true
fi

if [ -f /var/log/auth.log ]; then
  sudo tail -n 500 /var/log/auth.log > "$OUT_DIR/auth-tail.log" || true
fi

echo "Snapshot written to $OUT_DIR"
