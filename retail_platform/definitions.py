from pathlib import Path

from dagster import Definitions, load_asset_checks_from_modules, load_assets_from_modules
from dagster_dbt import DbtCliResource

from retail_platform.assets import checks, dbt_assets, ingestion
from retail_platform.schedules import nightly_dbt_schedule
from retail_platform.sensors import minio_landing_sensor

all_assets = load_assets_from_modules([ingestion, dbt_assets])
all_checks = load_asset_checks_from_modules([checks])

defs = Definitions(
    assets=all_assets,
    asset_checks=all_checks,
    schedules=[nightly_dbt_schedule],
    sensors=[minio_landing_sensor],
    resources={
        "dbt": DbtCliResource(
            project_dir=Path(__file__).resolve().parents[1] / "dbt" / "retail_warehouse",
            profiles_dir=Path(__file__).resolve().parents[1] / "dbt" / "retail_warehouse",
        )
    },
)
