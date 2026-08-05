FROM python:3.12-slim AS runtime

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    DAGSTER_HOME=/opt/dagster/storage

RUN apt-get update && apt-get install -y --no-install-recommends \
      build-essential curl git libpq-dev postgresql-client \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /opt/dagster/app
COPY pyproject.toml README.md ./
COPY retail_platform ./retail_platform
COPY dbt ./dbt
COPY dagster_home ./dagster_home
RUN pip install --upgrade pip && pip install .

RUN WAREHOUSE_HOST=localhost WAREHOUSE_PORT=5432 WAREHOUSE_DATABASE=labdb \
    WAREHOUSE_USER=labuser WAREHOUSE_PASSWORD=build_only WAREHOUSE_SSLMODE=disable \
    dbt parse --project-dir /opt/dagster/app/dbt/retail_warehouse --profiles-dir /opt/dagster/app/dbt/retail_warehouse

RUN useradd --create-home --uid 10001 dagster \
    && mkdir -p /opt/dagster/storage /opt/dagster/app/dbt/retail_warehouse/target \
    && chown -R dagster:dagster /opt/dagster
USER dagster

HEALTHCHECK --interval=30s --timeout=5s --start-period=30s --retries=3 CMD curl -fsS http://localhost:3000/server_info >/dev/null || exit 1
