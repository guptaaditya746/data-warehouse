# Monitoring integration

The existing cAdvisor, node-exporter, Prometheus, Grafana, and Dozzle services already cover host and container health. Add panels and alerts for:

- Dagster webserver, daemon, and code-server container health
- Container restart count, CPU, memory, and disk pressure
- PostgreSQL connection utilization and database size
- MinIO bucket growth
- Latest successful ingestion and dbt materialization
- Files in failed or quarantined state
- Rejected-row ratio
- Source freshness and SLA delays

Pipeline-level metrics are available in `metadata.source_files`, `metadata.ingestion_runs`, and `metadata.table_metrics`. Grafana can query PostgreSQL directly with a read-only monitoring role, or these values can later be exposed as Prometheus gauges.
