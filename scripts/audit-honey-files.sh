#!/usr/bin/env bash
set -euo pipefail

echo "== Mirrorwall Honey File Audit =="
echo

failures=0

check_file() {
  local file="$1"
  local expected_mode="${2:-}"

  if [ ! -f "$file" ]; then
    echo "MISSING: $file"
    failures=$((failures + 1))
    return
  fi

  echo "FOUND: $file"

  if grep -q "CANARY_TOKEN_PLACEHOLDER" "$file"; then
    echo "  WARN: placeholder canary value still present"
  fi

  if [ -n "$expected_mode" ]; then
    actual_mode="$(stat -f "%Lp" "$file" 2>/dev/null || stat -c "%a" "$file" 2>/dev/null || echo unknown)"
    echo "  mode: $actual_mode"
    if [ "$actual_mode" != "$expected_mode" ]; then
      echo "  WARN: expected mode $expected_mode"
    fi
  fi
}

check_file "deception/honey-files/prod_backup_access.env" ""
check_file "deception/honey-files/id_rsa_prod_backup" "600"
check_file "deception/fake-docs/prod-recovery-plan.md" ""

echo
if [ "$failures" -gt 0 ]; then
  echo "Honey file audit completed with $failures missing file(s)."
  exit 1
fi

echo "Honey file audit completed."
