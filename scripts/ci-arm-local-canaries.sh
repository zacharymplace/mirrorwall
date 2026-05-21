#!/usr/bin/env bash
set -euo pipefail

mkdir -p .mirrorwall.local

cat > .mirrorwall.local/prod_backup_access.env <<'CANARY'
# CI-only ignored canary overlay. Do not commit.

PROD_DB_HOST=finance-db.internal
PROD_DB_USER=backup_admin
PROD_DB_PASSWORD=MW_CI_CANARY_DB_PASSWORD

AWS_ACCESS_KEY_ID=MW_CI_CANARY_AWS_ACCESS_KEY
AWS_SECRET_ACCESS_KEY=MW_CI_CANARY_AWS_SECRET_KEY
CANARY

cat > .mirrorwall.local/id_rsa_prod_backup <<'CANARY'
-----BEGIN OPENSSH PRIVATE KEY-----
MW_CI_CANARY_FAKE_SSH_KEY_DO_NOT_USE
-----END OPENSSH PRIVATE KEY-----
CANARY

chmod 600 .mirrorwall.local/prod_backup_access.env
chmod 600 .mirrorwall.local/id_rsa_prod_backup
