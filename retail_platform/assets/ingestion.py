from dagster import AssetExecutionContext, AssetKey, MaterializeResult, asset

from retail_platform.resources.minio import ensure_buckets
from retail_platform.settings import get_settings
from retail_platform.utils.ingestion import ingest_minio_object


@asset(group_name="platform", description="Ensure required MinIO buckets exist.")
def minio_buckets(context: AssetExecutionContext) -> MaterializeResult:
    ensure_buckets()
    settings = get_settings()
    return MaterializeResult(metadata={
        "landing": settings.minio_landing_bucket,
        "archive": settings.minio_archive_bucket,
        "quarantine": settings.minio_quarantine_bucket,
    })


@asset(
    deps=[minio_buckets],
    key=AssetKey(["raw", "pending_files"]),
    group_name="ingestion",
    description="Ingest one MinIO object supplied through run config.",
    config_schema={"object_name": str},
)
def ingest_pending_file(context: AssetExecutionContext) -> MaterializeResult:
    object_name = context.op_config["object_name"]
    result = ingest_minio_object(object_name)
    return MaterializeResult(metadata=result)
