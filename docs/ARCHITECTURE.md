# Architecture

## Single-host deployment

All services run on the existing Docker host. Separation is by container and responsibility, not by VM:

- `retail-dagster-webserver`: UI and GraphQL endpoint
- `retail-dagster-daemon`: schedules, sensors, queued runs
- `retail-dagster-code`: user code and dbt CLI execution
- `postgres-lab`: warehouse plus Dagster metadata in the constrained lab setup
- `minio-lab`: source landing, archive, quarantine, artifacts

This follows the standard Dagster separation of webserver, daemon, and code location while respecting the one-server limit.

## Data layers

| Layer | Schema | Responsibility |
|---|---|---|
| Raw | `raw` | Immutable, append-oriented source records with batch lineage |
| Staging | `staging` | Source-aligned renaming, casting, standardization, deduplication |
| Intermediate | `intermediate` | Reusable joins and business integration |
| Marts | `marts` | Tested dimensions, facts, and operational marts |
| Metadata | `metadata` | Files, runs, rejects, reconciliation, metrics |
| Snapshots | `snapshots` | dbt SCD Type 2 history |

## Reliability choices

- SHA-256 file checksums make ingestion idempotent.
- Raw rows retain batch, file, row, source, and hash metadata.
- Invalid rows are quarantined in metadata while valid rows continue.
- dbt incremental models avoid unnecessary fact-table rebuilds.
- dbt tests become Dagster-visible asset checks through `dagster-dbt`.
- Reconciliation enforces `received = loaded + rejected`.
- Docker health checks and restart policies recover common process failures.
# Single-host lab deployment

Dagster is the only project container and binds only to `127.0.0.1:3000`. It reuses `postgres-lab`, `minio-lab`, and `metabase-lab` on the external `data-platform` network. This is a single-host lab compromise; PostgreSQL/MinIO/Grafana/Prometheus/Metabase are intentionally not defined here.
