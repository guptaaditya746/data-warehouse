# Retail data platform with Dagster and dbt

How can a downstream report distinguish a late delivery from a rejected row or a replay? Follow a file through the ingestion ledger before checking the final mart.

```text
MinIO landing → Dagster sensor → contract validation → PostgreSQL raw rows
                                       ↓                    ↓
                                  rejected rows       staging → intermediate → marts
```

## Trace a retry without starting services

With project dependencies and pytest installed, run `python -m pytest -q tests/unit/test_ingestion.py` from the root. The malformed quantity example should give zero accepted rows and one rejection. Inspect retail_platform/utils/ingestion.py alongside the test.

1. The sensor keys a run by object name. Replacing the content at a previously used name can leave a new version undiscovered. Give corrections a fresh path.
2. The database enforces uniqueness by file checksum. Identical bytes under a different name take the duplicate path. Verify the archive copy before considering landing cleanup complete. A global digest can also conflate identical bytes from different business contexts.
3. Check ingestion status and reconcile input rows against accepted and rejected rows. A successful dbt run only sees what reached raw storage. Inspect the contracts in dbt/retail_warehouse/models and trace a suspicious mart row backwards through intermediate and staging models.
4. Database writes and object moves cannot commit atomically. Reconcile checksums with archived objects after an interruption. Rehearse on isolated copies before replaying.

## Deployment context

The instructions below assume an existing host. Review port bindings and supply fresh local credentials before using them. Unit tests require no deployment.

A single-host, production-style data engineering project built around the services already running in the lab:

- PostgreSQL 16 as the warehouse and Dagster metadata store
- MinIO as landing, archive, quarantine, and artifact storage
- Dagster for asset orchestration, sensors, schedules, checks, retries, and backfills
- dbt Core for staging, intermediate, marts, tests, snapshots, contracts, and documentation
- Prometheus and Grafana for operational metrics
- Metabase as a read-only downstream consumer
- GitHub Actions for CI and immutable container delivery

The platform remains on one VM. Dagster is split into Docker services, not separate machines: webserver, daemon, and code server share one image and one host.

## Architecture

```text
MinIO landing
    │
    ▼
Dagster file sensor ──► Python validation + idempotent raw ingestion
    │
    ▼
PostgreSQL raw ──► dbt staging ──► dbt intermediate ──► dbt marts
    │                                                   │
    ├── metadata, rejects, reconciliation               ├── Metabase
    └── Dagster asset checks + dbt tests                 └── dbt docs/lineage

Prometheus/Grafana observe containers and pipeline metrics.
```

## Quick start

### 1. Prepare the shared Docker network

Find the network used by `postgres-lab` and `minio-lab`:

```bash
docker inspect postgres-lab --format '{{range $k,$v := .NetworkSettings.Networks}}{{$k}}{{"\n"}}{{end}}'
docker inspect minio-lab --format '{{range $k,$v := .NetworkSettings.Networks}}{{$k}}{{"\n"}}{{end}}'
```

Both services should share a network. If they do not, create and attach one:

```bash
docker network create data-platform 2>/dev/null || true
docker network connect data-platform postgres-lab 2>/dev/null || true
docker network connect data-platform minio-lab 2>/dev/null || true
```

### 2. Configure secrets

```bash
cp .env.example .env
chmod 600 .env
```

Set `WAREHOUSE_PASSWORD`, MinIO credentials, and the actual external Docker network name. Rotate the password that was previously shared before treating this as anything beyond a lab.

### 3. Bootstrap PostgreSQL

Run with a role that can create schemas and roles. The script is safe to rerun.

```bash
set -a; source .env; set +a
psql "postgresql://${WAREHOUSE_USER}:${WAREHOUSE_PASSWORD}@127.0.0.1:5432/${WAREHOUSE_DATABASE}" \
  -v ON_ERROR_STOP=1 -f sql/bootstrap/001_platform.sql
```

### 4. Stop the old development Dagster container

Port 3000 is currently occupied by `dagster-lab` running `dagster dev`.

```bash
docker stop dagster-lab
docker rm dagster-lab
```

### 5. Build and start the production-style Dagster services

```bash
docker compose build
docker compose up -d
```

Open Dagster at `http://127.0.0.1:3000`.

### 6. Upload sample files and execute

```bash
make seed-minio
make materialize
```

Alternatively, upload files under paths such as:

```text
landing/crm/customers/load_date=2026-08-05/customers.csv
landing/crm/products/load_date=2026-08-05/products.csv
landing/crm/sales/load_date=2026-08-05/sales.csv
landing/erp/customers/load_date=2026-08-05/customers.csv
landing/erp/locations/load_date=2026-08-05/locations.csv
landing/erp/categories/load_date=2026-08-05/categories.csv
```

The Dagster sensor detects unprocessed CSV objects, validates them, loads raw tables, and launches dbt assets.

## Common commands

```bash
make check          # local lint and unit tests
make dbt-build      # run all dbt models and tests
make dbt-docs       # generate dbt documentation
make materialize    # execute the complete Dagster asset job
make logs           # follow Dagster service logs
make smoke          # database and code-location smoke checks
make backup         # logical PostgreSQL backup to ./backups
```

## Existing service endpoints

| Service | Existing endpoint | Platform usage |
|---|---:|---|
| PostgreSQL | `127.0.0.1:5432` | Warehouse and Dagster metadata |
| MinIO | `127.0.0.1:9000-9001` | Landing/archive/quarantine/artifacts |
| Dagster | `127.0.0.1:3000` | Replaced with production-style services |
| Grafana | `127.0.0.1:3001` | Dashboards and alerts |
| Metabase | `127.0.0.1:3002` | Read-only consumption of marts |
| Prometheus | `127.0.0.1:9090` | Metrics collection |
| Dozzle | `127.0.0.1:9999` | Container logs |
| Adminer | `127.0.0.1:8088` | Database administration |

See `docs/RUNBOOK.md`, `docs/ARCHITECTURE.md`, and `docs/CI_CD.md` for the operating model.
