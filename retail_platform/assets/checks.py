from dagster import (
    AssetCheckExecutionContext,
    AssetCheckResult,
    AssetCheckSeverity,
    AssetKey,
    asset_check,
)

from retail_platform.resources.postgres import postgres_connection


@asset_check(asset=AssetKey(["raw", "pending_files"]), name="raw_reconciliation")
def raw_reconciliation(context: AssetCheckExecutionContext) -> AssetCheckResult:
    with postgres_connection() as conn, conn.cursor() as cur:
        cur.execute(
            """
            SELECT COUNT(*) AS failures
            FROM metadata.ingestion_runs
            WHERE status='SUCCEEDED'
              AND rows_received <> rows_loaded + rows_rejected
            """
        )
        failures = cur.fetchone()["failures"]
    return AssetCheckResult(passed=failures == 0, metadata={"failed_runs": failures})


@asset_check(asset=AssetKey(["raw", "pending_files"]), name="recent_ingestion_failures")
def recent_ingestion_failures(context: AssetCheckExecutionContext) -> AssetCheckResult:
    with postgres_connection() as conn, conn.cursor() as cur:
        cur.execute(
            """
            SELECT COUNT(*) AS failures
            FROM metadata.ingestion_runs
            WHERE status='FAILED' AND started_at >= CURRENT_TIMESTAMP - INTERVAL '24 hours'
            """
        )
        failures = cur.fetchone()["failures"]
    return AssetCheckResult(
        passed=failures == 0,
        severity=AssetCheckSeverity.WARN,
        metadata={"failures_last_24h": failures},
    )
