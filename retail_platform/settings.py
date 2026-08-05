from functools import lru_cache

from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")

    warehouse_host: str = "postgres-lab"
    warehouse_port: int = 5432
    warehouse_database: str = "labdb"
    warehouse_user: str = "labuser"
    warehouse_password: str
    warehouse_sslmode: str = "disable"

    minio_endpoint: str = "minio-lab:9000"
    minio_access_key: str
    minio_secret_key: str
    minio_secure: bool = False
    minio_landing_bucket: str = "data-landing"
    minio_archive_bucket: str = "data-archive"
    minio_quarantine_bucket: str = "data-quarantine"
    minio_artifact_bucket: str = "data-artifacts"

    alert_webhook_url: str | None = None
    environment: str = "production"

    @property
    def postgres_dsn(self) -> str:
        return (
            f"postgresql://{self.warehouse_user}:{self.warehouse_password}"
            f"@{self.warehouse_host}:{self.warehouse_port}/{self.warehouse_database}"
            f"?sslmode={self.warehouse_sslmode}"
        )


@lru_cache(maxsize=1)
def get_settings() -> Settings:
    return Settings()  # type: ignore[call-arg]
