#!/usr/bin/env bash
set -euo pipefail

echo "== Mirrorwall validation =="

required_files=(
  README.md
  docs/mission.md
  docs/ethical-boundaries.md
  docs/allowed-listeners.md
  inventory/assets.yaml
  inventory/services.yaml
  inventory/allowed-listeners.yaml
  inventory/allowed-listeners.ci.yaml
  deception/canary-map.yaml
  detections/rules.yaml
  scripts/audit-exposure.sh
  scripts/audit-honey-files.sh
  scripts/canary-status.sh
  scripts/canary-template.sh
  scripts/canary-overlay-init.sh
  scripts/canary-overlay-check.sh
  scripts/canary-arm-guide.sh
  scripts/service-decoy-template.sh
  scripts/service-decoy-deploy-guide.sh
  scripts/service-decoy-status.sh
  scripts/audit-all.sh
  scripts/classify-exposure.sh
  scripts/classify-exposure-json.sh
  scripts/collect-listeners.py
  scripts/listener-owner.sh
  scripts/allowlist-expired.sh
  scripts/risk-score.sh
  scripts/risk-explain.sh
  scripts/risk-summary.sh
  scripts/risk-top.sh
  scripts/risk-gate.sh
  scripts/risk-gate-json.sh
  scripts/review-log.sh
  scripts/review-open.sh
  scripts/review-clear.sh
  scripts/release-checkpoint.sh
  scripts/release-ready.sh
  scripts/release-summary.sh
  scripts/ci-artifacts-check.sh
  scripts/doctor.sh
  scripts/doctor-json.sh
  scripts/ci-arm-local-canaries.sh
  scripts/local-baseline-report.sh
  scripts/baseline-save.sh
  scripts/baseline-latest.sh
  scripts/baseline-json.sh
  scripts/baseline-save-json.sh
  scripts/baseline-diff.sh
  scripts/baseline-diff-json.sh
  scripts/baseline-health.sh
  scripts/baseline-health-json.sh
  scripts/baseline-health-gate.sh
  scripts/collect-snapshot.sh
  scripts/incident-close.sh
  scripts/lockdown-note.sh
  bin/mirrorwall
)

for file in "${required_files[@]}"; do
  if [ ! -f "$file" ]; then
    echo "Missing: $file"
    exit 1
  fi
done

echo "All required files present."
