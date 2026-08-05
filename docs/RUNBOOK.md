# Operations Runbook

## Daily checks

1. Open Dagster and confirm the latest sensor ticks and materializations.
2. Check failed dbt tests and Dagster asset checks.
3. Review the Grafana data-platform dashboard.
4. Check `metadata.source_files` for `FAILED` or `QUARANTINED` objects.
5. Confirm the latest successful ingestion and mart timestamps.

## Failed file

```sql
select *
from metadata.source_files
where processing_status in ('FAILED', 'QUARANTINED')
order by detected_at desc;
```

Correct the source file, upload it under a new object name, and let the sensor process it. The checksum prevents accidental replay of identical content.

## Reprocess a file

Reprocessing identical bytes is intentionally skipped. For an approved replay, either correct the content or remove the corresponding metadata and raw batch inside a controlled transaction. Record the reason in an incident ticket or Git issue.

## Backfill

Use Dagster asset selection to materialize only affected dbt assets. Sales models are incremental; use `dbt build --full-refresh --select <model>` only when changing grain, keys, or historical transformation logic.

## Restore

```bash
./scripts/restore_postgres.sh backups/labdb_<timestamp>.dump
```

Test restores monthly in a temporary database. A backup is not considered valid until restoration succeeds.

## Incident priorities

- P1: warehouse unavailable, repeated pipeline corruption, or data loss
- P2: critical source missed, critical dbt test failure, freshness SLA missed
- P3: noncritical rejects, warning checks, documentation defects
