select
    date_trunc('day', started_at)::date as run_date,
    count(*) as run_count,
    sum(rows_received) as rows_received,
    sum(rows_loaded) as rows_loaded,
    sum(rows_rejected) as rows_rejected,
    sum(rows_received) = sum(rows_loaded) + sum(rows_rejected) as reconciled,
    max(completed_at) as latest_completed_at
from metadata.ingestion_runs
group by 1
