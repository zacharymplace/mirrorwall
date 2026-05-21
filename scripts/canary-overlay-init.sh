#!/usr/bin/env bash
set -euo pipefail

overlay_dir=".mirrorwall.local"

mkdir -p "$overlay_dir"

copy_if_missing() {
  local src="$1"
  local dest="$2"
  local mode="${3:-600}"

  if [ ! -f "$src" ]; then
    echo "Missing template: $src"
    return 1
  fi

  if [ -f "$dest" ]; then
    echo "EXISTS: $dest"
  else
    cp "$src" "$dest"
    chmod "$mode" "$dest"
    echo "CREATED: $dest"
  fi
}

echo "== Mirrorwall Canary Overlay Init =="
echo

copy_if_missing "deception/honey-files/prod_backup_access.env" "$overlay_dir/prod_backup_access.env" "600"
copy_if_missing "deception/honey-files/id_rsa_prod_backup" "$overlay_dir/id_rsa_prod_backup" "600"

cat > "$overlay_dir/README.md" <<'README'
# Mirrorwall Local Canary Overlay

This folder is intentionally ignored by Git.

Paste real canary token values here, not in committed template files.

Files:
- prod_backup_access.env
- id_rsa_prod_backup
README

chmod 600 "$overlay_dir/README.md"

echo
echo "Next:"
echo "1. Paste real canary token values into .mirrorwall.local/prod_backup_access.env"
echo "2. Paste a real canary marker/key body into .mirrorwall.local/id_rsa_prod_backup"
echo "3. Run: ./bin/mirrorwall canary:status"
