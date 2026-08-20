#!/bin/bash
# restore-from-backup.sh: Restore databases from a backup directory
# Usage: ./restore-from-backup.sh <backup_dir>

set -e

BACKUP_DIR="${1:?Usage: $0 <backup_dir>}"
POSTGRES_USER="${POSTGRES_USER:-admin}"
CONTAINER_NAME="${CONTAINER_NAME:-centralized-postgres}"

if [ ! -d "$BACKUP_DIR" ]; then
    echo "Error: Backup directory not found: $BACKUP_DIR"
    exit 1
fi

echo "=== Restoring from $BACKUP_DIR ==="

for backup in "$BACKUP_DIR"/*.sql; do
    [ -e "$backup" ] || continue
    db=$(basename "$backup" .sql)
    echo "  - $db"

    # Drop existing database if exists
    docker exec "$CONTAINER_NAME" psql -U "$POSTGRES_USER" -c "DROP DATABASE IF EXISTS $db;" 2>/dev/null || true

    # Create fresh database
    docker exec "$CONTAINER_NAME" psql -U "$POSTGRES_USER" -c "CREATE DATABASE $db;"

    # Restore data
    docker exec -i "$CONTAINER_NAME" psql -U "$POSTGRES_USER" "$db" < "$backup"
done

echo "✓ Restore complete!"
