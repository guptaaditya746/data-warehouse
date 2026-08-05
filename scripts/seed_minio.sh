#!/usr/bin/env bash
set -euo pipefail
set -a; source .env; set +a
DATE_PART="${1:-$(date +%F)}"
MC_IMAGE="minio/mc:latest"
NETWORK="${DATA_PLATFORM_NETWORK:-data-platform}"

run_mc() {
  docker run --rm --network "$NETWORK" \
    -e MC_HOST_lab="http://${MINIO_ACCESS_KEY}:${MINIO_SECRET_KEY}@${MINIO_ENDPOINT}" \
    -v "$PWD/sample_data:/data:ro" "$MC_IMAGE" "$@"
}

for bucket in "$MINIO_LANDING_BUCKET" "$MINIO_ARCHIVE_BUCKET" "$MINIO_QUARANTINE_BUCKET" "$MINIO_ARTIFACT_BUCKET"; do
  run_mc mb --ignore-existing "lab/$bucket"
done

run_mc cp /data/crm/customers.csv "lab/${MINIO_LANDING_BUCKET}/crm/customers/load_date=${DATE_PART}/customers.csv"
run_mc cp /data/crm/products.csv "lab/${MINIO_LANDING_BUCKET}/crm/products/load_date=${DATE_PART}/products.csv"
run_mc cp /data/crm/sales.csv "lab/${MINIO_LANDING_BUCKET}/crm/sales/load_date=${DATE_PART}/sales.csv"
run_mc cp /data/erp/customers.csv "lab/${MINIO_LANDING_BUCKET}/erp/customers/load_date=${DATE_PART}/customers.csv"
run_mc cp /data/erp/locations.csv "lab/${MINIO_LANDING_BUCKET}/erp/locations/load_date=${DATE_PART}/locations.csv"
run_mc cp /data/erp/categories.csv "lab/${MINIO_LANDING_BUCKET}/erp/categories/load_date=${DATE_PART}/categories.csv"
echo "Sample files uploaded for ${DATE_PART}."
