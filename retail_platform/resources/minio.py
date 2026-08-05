from minio import Minio

from retail_platform.settings import get_settings


def minio_client() -> Minio:
    settings = get_settings()
    return Minio(
        settings.minio_endpoint,
        access_key=settings.minio_access_key,
        secret_key=settings.minio_secret_key,
        secure=settings.minio_secure,
    )


def ensure_buckets() -> None:
    settings = get_settings()
    client = minio_client()
    for bucket in (
        settings.minio_landing_bucket,
        settings.minio_archive_bucket,
        settings.minio_quarantine_bucket,
        settings.minio_artifact_bucket,
    ):
        if not client.bucket_exists(bucket):
            client.make_bucket(bucket)
