SHELL := /bin/bash
DC := docker compose

.PHONY: build up down restart logs check unit lint dbt-build dbt-docs materialize seed-minio smoke backup restore

build:
	$(DC) build

up:
	$(DC) up -d

down:
	$(DC) down

restart:
	$(DC) up -d --force-recreate

logs:
	$(DC) logs -f --tail=200

unit:
	pytest --cov=retail_platform --cov-report=term-missing

lint:
	ruff check .
	ruff format --check .

check: lint unit
	python -m compileall retail_platform
	docker compose config --quiet

seed-minio:
	./scripts/seed_minio.sh

materialize:
	$(DC) exec dagster-code dagster asset materialize -m retail_platform.definitions --select '*'

dbt-build:
	$(DC) exec dagster-code dbt build --project-dir /app/dbt/retail_warehouse --profiles-dir /app/dbt/retail_warehouse

dbt-docs:
	$(DC) exec dagster-code dbt docs generate --project-dir /app/dbt/retail_warehouse --profiles-dir /app/dbt/retail_warehouse

smoke:
	./scripts/smoke_test.sh

backup:
	./scripts/backup_postgres.sh

restore:
	@echo "Usage: ./scripts/restore_postgres.sh backups/<file>.dump"
