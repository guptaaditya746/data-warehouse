BEGIN;

CREATE SCHEMA IF NOT EXISTS raw;
CREATE SCHEMA IF NOT EXISTS staging;
CREATE SCHEMA IF NOT EXISTS intermediate;
CREATE SCHEMA IF NOT EXISTS marts;
CREATE SCHEMA IF NOT EXISTS metadata;
CREATE SCHEMA IF NOT EXISTS snapshots;

CREATE TABLE IF NOT EXISTS metadata.source_files (
    source_file_id     BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    source_system      TEXT NOT NULL,
    entity_name        TEXT NOT NULL,
    bucket_name        TEXT NOT NULL,
    object_path        TEXT NOT NULL,
    file_name          TEXT NOT NULL,
    file_checksum      TEXT NOT NULL,
    file_size_bytes    BIGINT NOT NULL CHECK (file_size_bytes >= 0),
    detected_at        TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    processing_status  TEXT NOT NULL CHECK (processing_status IN (
        'DETECTED','VALIDATING','VALIDATED','LOADING','LOADED',
        'TRANSFORMED','FAILED','QUARANTINED','ARCHIVED'
    )),
    processed_at       TIMESTAMPTZ,
    row_count          INTEGER CHECK (row_count IS NULL OR row_count >= 0),
    rejected_count     INTEGER CHECK (rejected_count IS NULL OR rejected_count >= 0),
    batch_id           UUID,
    error_message      TEXT,
    UNIQUE (bucket_name, object_path),
    UNIQUE (file_checksum)
);

CREATE TABLE IF NOT EXISTS metadata.ingestion_runs (
    run_id             UUID PRIMARY KEY,
    source_file_id     BIGINT NOT NULL REFERENCES metadata.source_files(source_file_id),
    started_at         TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    completed_at       TIMESTAMPTZ,
    status             TEXT NOT NULL CHECK (status IN ('STARTED','SUCCEEDED','FAILED')),
    rows_received      INTEGER NOT NULL DEFAULT 0,
    rows_loaded        INTEGER NOT NULL DEFAULT 0,
    rows_rejected      INTEGER NOT NULL DEFAULT 0,
    error_message      TEXT,
    CHECK (rows_received = rows_loaded + rows_rejected OR status <> 'SUCCEEDED')
);

CREATE TABLE IF NOT EXISTS metadata.rejected_records (
    rejection_id       BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    run_id             UUID NOT NULL REFERENCES metadata.ingestion_runs(run_id),
    source_file_id     BIGINT NOT NULL REFERENCES metadata.source_files(source_file_id),
    source_row_number  INTEGER,
    raw_record         JSONB,
    rejection_reason   TEXT NOT NULL,
    rejected_at        TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS metadata.table_metrics (
    metric_id          BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    asset_key          TEXT NOT NULL,
    partition_key      TEXT,
    measured_at        TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    row_count          BIGINT,
    null_key_count     BIGINT,
    duplicate_count    BIGINT,
    max_loaded_at      TIMESTAMPTZ,
    metric_payload     JSONB NOT NULL DEFAULT '{}'::jsonb
);

CREATE TABLE IF NOT EXISTS raw.crm_customers (
    customer_id        INTEGER,
    customer_number    TEXT,
    first_name         TEXT,
    last_name          TEXT,
    marital_status     TEXT,
    gender             TEXT,
    created_date       DATE,
    _batch_id          UUID NOT NULL,
    _source_file_id    BIGINT NOT NULL REFERENCES metadata.source_files(source_file_id),
    _source_file       TEXT NOT NULL,
    _source_system     TEXT NOT NULL DEFAULT 'crm',
    _ingested_at       TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    _row_number        INTEGER NOT NULL,
    _record_hash       TEXT NOT NULL,
    UNIQUE (_source_file_id, _row_number)
);

CREATE TABLE IF NOT EXISTS raw.crm_products (
    product_id         INTEGER,
    product_key        TEXT,
    product_name       TEXT,
    product_cost       NUMERIC(18,2),
    product_line       TEXT,
    start_date         DATE,
    end_date           DATE,
    _batch_id          UUID NOT NULL,
    _source_file_id    BIGINT NOT NULL REFERENCES metadata.source_files(source_file_id),
    _source_file       TEXT NOT NULL,
    _source_system     TEXT NOT NULL DEFAULT 'crm',
    _ingested_at       TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    _row_number        INTEGER NOT NULL,
    _record_hash       TEXT NOT NULL,
    UNIQUE (_source_file_id, _row_number)
);

CREATE TABLE IF NOT EXISTS raw.crm_sales (
    order_number       TEXT,
    product_key        TEXT,
    customer_id        INTEGER,
    order_date         DATE,
    shipping_date      DATE,
    due_date           DATE,
    sales_amount       NUMERIC(18,2),
    quantity           INTEGER,
    unit_price         NUMERIC(18,2),
    _batch_id          UUID NOT NULL,
    _source_file_id    BIGINT NOT NULL REFERENCES metadata.source_files(source_file_id),
    _source_file       TEXT NOT NULL,
    _source_system     TEXT NOT NULL DEFAULT 'crm',
    _ingested_at       TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    _row_number        INTEGER NOT NULL,
    _record_hash       TEXT NOT NULL,
    UNIQUE (_source_file_id, _row_number)
);

CREATE TABLE IF NOT EXISTS raw.erp_customers (
    customer_number    TEXT,
    birth_date         DATE,
    gender             TEXT,
    _batch_id          UUID NOT NULL,
    _source_file_id    BIGINT NOT NULL REFERENCES metadata.source_files(source_file_id),
    _source_file       TEXT NOT NULL,
    _source_system     TEXT NOT NULL DEFAULT 'erp',
    _ingested_at       TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    _row_number        INTEGER NOT NULL,
    _record_hash       TEXT NOT NULL,
    UNIQUE (_source_file_id, _row_number)
);

CREATE TABLE IF NOT EXISTS raw.erp_locations (
    customer_number    TEXT,
    country             TEXT,
    _batch_id          UUID NOT NULL,
    _source_file_id    BIGINT NOT NULL REFERENCES metadata.source_files(source_file_id),
    _source_file       TEXT NOT NULL,
    _source_system     TEXT NOT NULL DEFAULT 'erp',
    _ingested_at       TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    _row_number        INTEGER NOT NULL,
    _record_hash       TEXT NOT NULL,
    UNIQUE (_source_file_id, _row_number)
);

CREATE TABLE IF NOT EXISTS raw.erp_categories (
    category_id        TEXT,
    category           TEXT,
    subcategory        TEXT,
    maintenance        TEXT,
    _batch_id          UUID NOT NULL,
    _source_file_id    BIGINT NOT NULL REFERENCES metadata.source_files(source_file_id),
    _source_file       TEXT NOT NULL,
    _source_system     TEXT NOT NULL DEFAULT 'erp',
    _ingested_at       TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    _row_number        INTEGER NOT NULL,
    _record_hash       TEXT NOT NULL,
    UNIQUE (_source_file_id, _row_number)
);

CREATE INDEX IF NOT EXISTS idx_source_files_status ON metadata.source_files(processing_status);
CREATE INDEX IF NOT EXISTS idx_raw_sales_order_date ON raw.crm_sales(order_date);
CREATE INDEX IF NOT EXISTS idx_raw_sales_ingested_at ON raw.crm_sales(_ingested_at);
CREATE INDEX IF NOT EXISTS idx_raw_customers_id ON raw.crm_customers(customer_id);
CREATE INDEX IF NOT EXISTS idx_raw_products_key ON raw.crm_products(product_key);

COMMIT;
