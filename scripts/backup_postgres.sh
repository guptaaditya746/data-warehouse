#!/usr/bin/env bash
set -euo pipefail
set -a; source .env; set +a
mkdir -p backups
STAMP=$(date -u +%Y%m%dT%H%M%SZ)
OUT="backups/${WAREHOUSE_DATABASE}_${STAMP}.dump"
PGPASSWORD="$WAREHOUSE_PASSWORD" pg_dump \
  -h 127.0.0.1 -p "$WAREHOUSE_PORT" -U "$WAREHOUSE_USER" -d "$WAREHOUSE_DATABASE" \
  --format=custom --no-owner --file "$OUT"
sha256sum "$OUT" > "${OUT}.sha256"
find backups -type f -mtime +30 -delete
echo "$OUT"
