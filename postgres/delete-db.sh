#!/bin/bash
# delete-db.sh: Remove database and user for an app
# Usage: ./delete-db.sh <app_name>

set -e

APP_NAME="${1:?Usage: $0 <app_name>}"
POSTGRES_USER="${POSTGRES_USER:-admin}"
CONTAINER_NAME="${CONTAINER_NAME:-centralized-postgres}"

echo "This will delete:"
echo "  - Database: ${APP_NAME}_db"
echo "  - User: ${APP_NAME}_user"
echo ""
read -p "Are you sure? (type 'yes' to confirm): " confirm

if [ "$confirm" != "yes" ]; then
    echo "Aborted."
    exit 1
fi

echo "Deleting..."

# Terminate connections to database
docker exec "$CONTAINER_NAME" psql -U "$POSTGRES_USER" -c "SELECT pg_terminate_backend(pid) FROM pg_stat_activity WHERE datname = '${APP_NAME}_db' AND pid != pg_backend_pid();" 2>/dev/null || true

# Drop database
docker exec "$CONTAINER_NAME" psql -U "$POSTGRES_USER" -c "DROP DATABASE ${APP_NAME}_db;"

# Drop user
docker exec "$CONTAINER_NAME" psql -U "$POSTGRES_USER" -c "DROP USER ${APP_NAME}_user;"

echo "✓ Deleted ${APP_NAME}_db and ${APP_NAME}_user"
