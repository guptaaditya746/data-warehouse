from dagster import (
    AssetKey,
    AssetSelection,
    DefaultSensorStatus,
    RunRequest,
    SensorEvaluationContext,
    sensor,
)

from retail_platform.resources.minio import ensure_buckets, minio_client
from retail_platform.settings import get_settings
from retail_platform.utils.ingestion import parse_object_identity


@sensor(
    minimum_interval_seconds=30,
    default_status=DefaultSensorStatus.RUNNING,
    asset_selection=AssetSelection.keys(AssetKey(["raw", "pending_files"])),
)
def minio_landing_sensor(context: SensorEvaluationContext):
    ensure_buckets()
    settings = get_settings()
    client = minio_client()
    cursor = context.cursor or ""
    candidates = sorted(
        obj.object_name
        for obj in client.list_objects(settings.minio_landing_bucket, recursive=True)
        if obj.object_name and obj.object_name > cursor and obj.object_name.lower().endswith(".csv")
    )
    if not candidates:
        return
    latest = cursor
    for object_name in candidates:
        try:
            parse_object_identity(object_name)
        except ValueError:
            context.log.warning("Skipping unsupported object path: %s", object_name)
            latest = max(latest, object_name)
            continue
        yield RunRequest(
            run_key=f"minio:{object_name}",
            run_config={
                "ops": {
                    "raw__pending_files": {
                        "config": {"object_name": object_name}
                    }
                }
            },
            tags={"source_object": object_name},
        )
        latest = max(latest, object_name)
    context.update_cursor(latest)
