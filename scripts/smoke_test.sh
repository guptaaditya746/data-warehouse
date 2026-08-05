#!/usr/bin/env bash
set -euo pipefail
set -a; source .env; set +a

docker compose ps
curl -fsS "http://127.0.0.1:${DAGSTER_WEBSERVER_PORT:-3000}/server_info" >/dev/null
PGPASSWORD="$WAREHOUSE_PASSWORD" psql \
  -h 127.0.0.1 -p "$WAREHOUSE_PORT" -U "$WAREHOUSE_USER" -d "$WAREHOUSE_DATABASE" \
  -v ON_ERROR_STOP=1 -c "select current_database(), current_timestamp;"
docker compose exec -T dagster-code dagster definitions validate -m retail_platform.definitions
echo "Smoke test passed."
