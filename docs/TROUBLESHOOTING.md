# Troubleshooting

The lab uses one Dagster container and existing PostgreSQL/MinIO services on the external `data-platform` network.

## Dagster

Check `docker compose ps` and `docker logs --tail=100 dagster-lab`. Validate with `docker exec dagster-lab dagster definitions validate -f /opt/dagster/app/retail_platform/definitions.py`.

## PostgreSQL

From the container, use `PGPASSWORD="$WAREHOUSE_PASSWORD" psql -h postgres-lab -U "$WAREHOUSE_USER" -d labdb`. Never put the password in a command recorded in shell history.

## MinIO

Confirm DNS with `getent hosts minio-lab`, then use the Python MinIO client or `mc` with credentials supplied from `.env`. Failed objects remain available for quarantine handling.

## dbt

Run `dbt debug`, `dbt parse`, and `dbt build` from `/opt/dagster/app/dbt/retail_warehouse`. Check `target/manifest.json` exists before starting Dagster.

## Storage compromise

The existing Dagster storage filesystem rejects ownership changes, so this constrained lab runs `dagster-lab` as root without privileged mode or Docker socket access. Replace the storage backend/filesystem before treating this as a multi-user production deployment.
