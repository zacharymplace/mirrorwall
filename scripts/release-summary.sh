#!/usr/bin/env bash
set -euo pipefail

echo "== Mirrorwall Release Summary =="
echo

echo "Version tags:"
git tag --list 'v*' --sort=-v:refname | head -n 10

echo
echo "Current branch:"
git status --short --branch

echo
echo "Release readiness:"
./bin/mirrorwall release:ready

echo
echo "Baseline diff:"
./bin/mirrorwall baseline:diff || true
