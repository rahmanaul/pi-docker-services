#!/bin/bash
# list-dbs.sh: List all databases and users

set -e

POSTGRES_USER="${POSTGRES_USER:-admin}"
CONTAINER_NAME="${CONTAINER_NAME:-centralized-postgres}"

echo "=== Databases ==="
docker exec "$CONTAINER_NAME" psql -U "$POSTGRES_USER" -c "SELECT datname FROM pg_database WHERE datistemplate = false ORDER BY datname;" -t

echo ""
echo "=== Users (excluding system users) ==="
docker exec "$CONTAINER_NAME" psql -U "$POSTGRES_USER" -c "SELECT usename FROM pg_user WHERE usename NOT IN ('postgres', '$POSTGRES_USER') ORDER BY usename;" -t
