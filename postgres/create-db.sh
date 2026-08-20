#!/bin/bash
# create-db.sh: Create a new database and user for an app
# Usage: ./create-db.sh <app_name> [password]

set -e

APP_NAME="${1:?Usage: $0 <app_name> [password]}"
PASSWORD="${2:-$(openssl rand -base64 16 | tr -d '/+=')}"
POSTGRES_USER="${POSTGRES_USER:-admin}"
CONTAINER_NAME="${CONTAINER_NAME:-centralized-postgres}"

echo "Creating database and user for: $APP_NAME"

# Create database
docker exec "$CONTAINER_NAME" psql -U "$POSTGRES_USER" -c "CREATE DATABASE ${APP_NAME}_db;"

# Create user with password
docker exec "$CONTAINER_NAME" psql -U "$POSTGRES_USER" -c "CREATE USER ${APP_NAME}_user WITH PASSWORD '$PASSWORD';"

# Grant privileges
docker exec "$CONTAINER_NAME" psql -U "$POSTGRES_USER" -c "GRANT ALL PRIVILEGES ON DATABASE ${APP_NAME}_db TO ${APP_NAME}_user;"

# Grant schema permissions (required for actual table creation)
docker exec "$CONTAINER_NAME" psql -U "$POSTGRES_USER" -d "${APP_NAME}_db" -c "GRANT ALL ON SCHEMA public TO ${APP_NAME}_user;"
docker exec "$CONTAINER_NAME" psql -U "$POSTGRES_USER" -d "${APP_NAME}_db" -c "ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON TABLES TO ${APP_NAME}_user;"

echo "✓ Database: ${APP_NAME}_db"
echo "✓ User: ${APP_NAME}_user"
echo "✓ Password: $PASSWORD"
echo ""
echo "Connection string:"
echo "  postgresql://${APP_NAME}_user:${PASSWORD}@centralized-postgres:5432/${APP_NAME}_db"
echo ""
echo "From host:"
echo "  postgresql://${APP_NAME}_user:${PASSWORD}@localhost:5432/${APP_NAME}_db"
