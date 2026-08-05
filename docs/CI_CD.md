# CI/CD

## Pull requests

CI creates isolated PostgreSQL and MinIO services and then runs:

1. Ruff lint and format validation
2. pytest unit tests with coverage threshold
3. PostgreSQL bootstrap
4. dbt dependency resolution and parsing
5. dbt build, including tests
6. Dagster definition validation
7. Docker Compose validation
8. Container image build

No CI job connects to the lab database.

## Releases

A version tag builds an immutable image, publishes it to GHCR, and generates a build-provenance attestation. Deployment is a separate, manually gated workflow using a self-hosted runner on the Docker server.

## Secrets

The self-hosted runner receives the path to a root-readable production environment file through the `PRODUCTION_ENV_FILE` environment variable. Database and MinIO secrets are never stored in the repository.

## Rollback

Redeploy the previous immutable SHA tag through the deployment workflow. Database schema changes should be backward compatible for at least one release whenever possible.
