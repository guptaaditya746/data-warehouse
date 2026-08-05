import csv
import hashlib
import io
import json
import uuid
from dataclasses import dataclass
from datetime import date
from decimal import Decimal, InvalidOperation
from pathlib import PurePosixPath

from psycopg import sql

from retail_platform.resources.minio import minio_client
from retail_platform.resources.postgres import postgres_connection
from retail_platform.settings import get_settings
from retail_platform.utils.contracts import CONTRACTS, EntityContract


@dataclass(frozen=True)
class ObjectIdentity:
    source_system: str
    entity_name: str
    object_name: str


def parse_object_identity(object_name: str) -> ObjectIdentity:
    parts = PurePosixPath(object_name).parts
    if len(parts) < 3:
        raise ValueError("Object path must be <source>/<entity>/.../<file>.csv")
    source, entity = parts[0].lower(), parts[1].lower()
    if (source, entity) not in CONTRACTS:
        raise ValueError(f"Unsupported source/entity: {source}/{entity}")
    if not object_name.lower().endswith(".csv"):
        raise ValueError("Only CSV files are accepted")
    return ObjectIdentity(source, entity, object_name)


def checksum_bytes(payload: bytes) -> str:
    return hashlib.sha256(payload).hexdigest()


def record_hash(record: dict[str, object]) -> str:
    canonical = json.dumps(record, sort_keys=True, default=str, separators=(",", ":"))
    return hashlib.sha256(canonical.encode()).hexdigest()


def _convert(value: str, column: str, contract: EntityContract) -> object:
    value = value.strip()
    if value == "":
        return None
    if column in contract.integer_columns:
        return int(value)
    if column in contract.numeric_columns:
        try:
            return Decimal(value)
        except InvalidOperation as exc:
            raise ValueError(f"{column} is not numeric") from exc
    if column in contract.date_columns:
        return date.fromisoformat(value)
    return value


def validate_and_parse(payload: bytes, contract: EntityContract) -> tuple[list[dict[str, object]], list[dict[str, object]]]:
    text = payload.decode("utf-8-sig")
    reader = csv.DictReader(io.StringIO(text))
    if reader.fieldnames is None:
        raise ValueError("CSV has no header")
    missing = set(contract.required_columns) - set(reader.fieldnames)
    if missing:
        raise ValueError(f"Missing required columns: {sorted(missing)}")

    valid: list[dict[str, object]] = []
    rejected: list[dict[str, object]] = []
    for row_number, row in enumerate(reader, start=2):
        try:
            converted = {
                column: _convert(row.get(column, ""), column, contract)
                for column in contract.required_columns
            }
            valid.append({**converted, "_row_number": row_number})
        except (ValueError, TypeError) as exc:
            rejected.append({"row_number": row_number, "record": row, "reason": str(exc)})
    return valid, rejected


def ingest_minio_object(object_name: str) -> dict[str, object]:
    settings = get_settings()
    client = minio_client()
    identity = parse_object_identity(object_name)
    contract = CONTRACTS[(identity.source_system, identity.entity_name)]

    response = client.get_object(settings.minio_landing_bucket, object_name)
    try:
        payload = response.read()
    finally:
        response.close()
        response.release_conn()

    checksum = checksum_bytes(payload)
    stat = client.stat_object(settings.minio_landing_bucket, object_name)
    batch_id = uuid.uuid4()
    run_id = uuid.uuid4()

    with postgres_connection() as conn:
        with conn.cursor() as cur:
            cur.execute(
                """
                INSERT INTO metadata.source_files (
                    source_system, entity_name, bucket_name, object_path, file_name,
                    file_checksum, file_size_bytes, processing_status, batch_id
                ) VALUES (%s,%s,%s,%s,%s,%s,%s,'VALIDATING',%s)
                ON CONFLICT (file_checksum) DO NOTHING
                RETURNING source_file_id
                """,
                (
                    identity.source_system, identity.entity_name, settings.minio_landing_bucket,
                    object_name, PurePosixPath(object_name).name, checksum, stat.size, batch_id,
                ),
            )
            inserted = cur.fetchone()
            if inserted is None:
                # A byte-identical re-delivery is already represented in metadata.
                # Retire the duplicate object so it cannot remain in the landing queue.
                from minio.commonconfig import CopySource
                client.copy_object(
                    settings.minio_archive_bucket,
                    f"duplicates/{object_name}",
                    CopySource(settings.minio_landing_bucket, object_name),
                )
                client.remove_object(settings.minio_landing_bucket, object_name)
                return {"status": "SKIPPED_DUPLICATE", "object_name": object_name, "checksum": checksum}
            source_file_id = inserted["source_file_id"]
            cur.execute(
                "INSERT INTO metadata.ingestion_runs (run_id, source_file_id, status) VALUES (%s,%s,'STARTED')",
                (run_id, source_file_id),
            )

        try:
            valid_rows, rejected_rows = validate_and_parse(payload, contract)
            with conn.cursor() as cur:
                cur.execute(
                    "UPDATE metadata.source_files SET processing_status='LOADING' WHERE source_file_id=%s",
                    (source_file_id,),
                )
                table_schema, table_name = contract.table_name.split(".", maxsplit=1)
                data_columns = list(contract.required_columns)
                all_columns = data_columns + [
                    "_batch_id", "_source_file_id", "_source_file", "_source_system",
                    "_row_number", "_record_hash",
                ]
                insert_stmt = sql.SQL("INSERT INTO {}.{} ({}) VALUES ({}) ON CONFLICT DO NOTHING").format(
                    sql.Identifier(table_schema), sql.Identifier(table_name),
                    sql.SQL(",").join(map(sql.Identifier, all_columns)),
                    sql.SQL(",").join(sql.Placeholder() for _ in all_columns),
                )
                for row in valid_rows:
                    base = {column: row[column] for column in data_columns}
                    values = [base[column] for column in data_columns] + [
                        batch_id, source_file_id, object_name, identity.source_system,
                        row["_row_number"], record_hash(base),
                    ]
                    cur.execute(insert_stmt, values)
                for rejected in rejected_rows:
                    cur.execute(
                        """
                        INSERT INTO metadata.rejected_records
                            (run_id, source_file_id, source_row_number, raw_record, rejection_reason)
                        VALUES (%s,%s,%s,%s::jsonb,%s)
                        """,
                        (run_id, source_file_id, rejected["row_number"], json.dumps(rejected["record"]), rejected["reason"]),
                    )
                cur.execute(
                    """
                    UPDATE metadata.ingestion_runs
                    SET completed_at=CURRENT_TIMESTAMP, status='SUCCEEDED',
                        rows_received=%s, rows_loaded=%s, rows_rejected=%s
                    WHERE run_id=%s
                    """,
                    (len(valid_rows) + len(rejected_rows), len(valid_rows), len(rejected_rows), run_id),
                )
                cur.execute(
                    """
                    UPDATE metadata.source_files
                    SET processing_status='LOADED', processed_at=CURRENT_TIMESTAMP,
                        row_count=%s, rejected_count=%s
                    WHERE source_file_id=%s
                    """,
                    (len(valid_rows), len(rejected_rows), source_file_id),
                )
            conn.commit()
        except Exception as exc:
            conn.rollback()
            with conn.cursor() as cur:
                cur.execute(
                    "UPDATE metadata.source_files SET processing_status='FAILED', error_message=%s WHERE source_file_id=%s",
                    (str(exc), source_file_id),
                )
                cur.execute(
                    "UPDATE metadata.ingestion_runs SET completed_at=CURRENT_TIMESTAMP, status='FAILED', error_message=%s WHERE run_id=%s",
                    (str(exc), run_id),
                )
            conn.commit()
            quarantine_name = f"failed/{object_name}"
            client.copy_object(
                settings.minio_quarantine_bucket,
                quarantine_name,
                __import__("minio.commonconfig", fromlist=["CopySource"]).CopySource(settings.minio_landing_bucket, object_name),
            )
            raise

    archive_name = f"processed/{object_name}"
    from minio.commonconfig import CopySource
    client.copy_object(settings.minio_archive_bucket, archive_name, CopySource(settings.minio_landing_bucket, object_name))
    client.remove_object(settings.minio_landing_bucket, object_name)
    with postgres_connection() as conn:
        with conn.cursor() as cur:
            cur.execute(
                "UPDATE metadata.source_files SET processing_status='ARCHIVED' WHERE source_file_id=%s",
                (source_file_id,),
            )
        conn.commit()
    return {
        "status": "SUCCEEDED",
        "object_name": object_name,
        "source_file_id": source_file_id,
        "batch_id": str(batch_id),
        "rows_loaded": len(valid_rows),
        "rows_rejected": len(rejected_rows),
    }
