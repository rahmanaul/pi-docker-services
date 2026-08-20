#!/bin/bash
# upgrade.sh: Upgrade Postgres to a new major version
# Usage: ./upgrade.sh <new_version>
# Example: ./upgrade.sh 17

set -e

NEW_VERSION="${1:?Usage: $0 <new_version> (e.g., 17)}"
POSTGRES_USER="${POSTGRES_USER:-admin}"
BACKUP_DIR="./backups/pre-upgrade-$(date +%Y%m%d_%H%M%S)"
CONTAINER_NAME="${CONTAINER_NAME:-centralized-postgres}"

echo "=== Postgres Upgrade: 16 → $NEW_VERSION ==="
echo ""
echo "This will:"
echo "1. Backup all databases to $BACKUP_DIR"
echo "2. Stop current Postgres"
echo "3. Upgrade docker image to postgres:$NEW_VERSION-alpine"
echo "4. Restore all databases"
echo ""
echo "⚠️  There will be downtime during the migration."
read -p "Continue? (type 'yes' to confirm): " confirm

if [ "$confirm" != "yes" ]; then
    echo "Aborted."
    exit 1
fi

mkdir -p "$BACKUP_DIR"

echo "Step 1: Backing up databases..."
databases=$(docker exec "$CONTAINER_NAME" psql -U "$POSTGRES_USER" -c "SELECT datname FROM pg_database WHERE datistemplate = false AND datname != 'postgres';" -t)

for db in $databases; do
    echo "  - $db"
    docker exec "$CONTAINER_NAME" pg_dump -U "$POSTGRES_USER" "$db" > "$BACKUP_DIR/${db}.sql"
done

echo "Step 2: Stopping container..."
docker compose down

echo "Step 3: Updating image tag..."
sed -i "s/postgres:[0-9]*-alpine/postgres:${NEW_VERSION}-alpine/" docker-compose.yml

echo "Step 4: Starting new Postgres..."
docker compose up -d

echo "Waiting for Postgres to be ready..."
sleep 10
until docker exec "$CONTAINER_NAME" pg_isready -U "$POSTGRES_USER" > /dev/null 2>&1; do
    echo "  Waiting..."
    sleep 2
done

echo "Step 5: Restoring databases..."
for backup in "$BACKUP_DIR"/*.sql; do
    db=$(basename "$backup" .sql)
    echo "  - $db"

    # Create database (might fail if exists, that's ok)
    docker exec "$CONTAINER_NAME" psql -U "$POSTGRES_USER" -c "CREATE DATABASE $db;" 2>/dev/null || true

    # Restore data
    docker exec -i "$CONTAINER_NAME" psql -U "$POSTGRES_USER" "$db" < "$backup"
done

echo ""
echo "✓ Upgrade complete!"
echo "  Backups saved to: $BACKUP_DIR"
echo ""
echo "Test your apps. If anything breaks, you can restore from backup."
echo "To rollback: ./restore-from-backup.sh $BACKUP_DIR"
