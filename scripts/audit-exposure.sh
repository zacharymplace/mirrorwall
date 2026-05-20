#!/usr/bin/env bash
set -euo pipefail

echo "== Mirrorwall Exposure Audit =="
echo

echo "== Hostname =="
hostname || true
echo

echo "== Listening ports =="
if command -v ss >/dev/null 2>&1; then
  ss -tulpen
elif command -v lsof >/dev/null 2>&1; then
  lsof -nP -iTCP -sTCP:LISTEN
else
  echo "No ss or lsof found."
fi

echo
./scripts/classify-exposure.sh

echo
echo "== UFW status =="
if command -v ufw >/dev/null 2>&1; then
  sudo ufw status verbose || true
else
  echo "ufw not installed."
fi

echo
echo "== Docker published ports =="
if ! command -v docker >/dev/null 2>&1; then
  echo "docker not installed."
elif ! docker info >/dev/null 2>&1; then
  echo "docker unavailable or daemon not running."
else
  docker ps --format 'table {{.Names}}\t{{.Image}}\t{{.Ports}}'
fi
