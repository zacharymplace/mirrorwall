#!/usr/bin/env bash
set -euo pipefail

echo "== Mirrorwall Release Ready =="
echo

echo "== 1. Run release checkpoint =="
./bin/mirrorwall release:checkpoint

echo
echo "== 2. Require clean git tree =="
if [ -n "$(git status --short)" ]; then
  echo "Release not ready: git tree is dirty."
  git status --short
  exit 1
fi

echo "Git tree is clean."
echo
echo "== Release ready =="
