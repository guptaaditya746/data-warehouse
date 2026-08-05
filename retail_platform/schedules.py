from dagster import AssetSelection, ScheduleDefinition, define_asset_job

from retail_platform.assets.dbt_assets import retail_dbt_assets

nightly_dbt_job = define_asset_job(
    "nightly_dbt_build",
    selection=AssetSelection.assets(retail_dbt_assets),
)

nightly_dbt_schedule = ScheduleDefinition(
    job=nightly_dbt_job,
    cron_schedule="30 2 * * *",
    execution_timezone="Europe/Berlin",
)
