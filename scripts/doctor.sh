#!/usr/bin/env bash
set -euo pipefail

echo "== Mirrorwall Doctor =="
echo

echo "== Validate =="
./bin/mirrorwall validate

echo
echo "== Baseline Health =="
./bin/mirrorwall baseline:health

echo
echo "== Risk Gate =="
./bin/mirrorwall risk:gate 25

echo
echo "== Release Checkpoint =="
./bin/mirrorwall release:checkpoint

echo
echo "== Doctor passed =="
