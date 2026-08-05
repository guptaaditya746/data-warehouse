#!/usr/bin/env bash
set -euo pipefail
FILE=${1:?Usage: restore_postgres.sh backups/file.dump}
set -a; source .env; set +a
PGPASSWORD="$WAREHOUSE_PASSWORD" pg_restore \
  -h 127.0.0.1 -p "$WAREHOUSE_PORT" -U "$WAREHOUSE_USER" -d "$WAREHOUSE_DATABASE" \
  --clean --if-exists --no-owner "$FILE"
