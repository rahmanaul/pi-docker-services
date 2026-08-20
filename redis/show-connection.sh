#!/bin/bash
# show-connection.sh: Display Redis connection info

CONTAINER_NAME="${CONTAINER_NAME:-centralized-redis}"
REDIS_PASSWORD="${REDIS_PASSWORD:-changeme}"

echo "=== Redis Connection Info ==="
echo ""
echo "Container: $CONTAINER_NAME"
echo "Host: centralized-redis"
echo "Port: 6379"
echo "Password: $REDIS_PASSWORD"
echo ""
echo "Node.js:"
echo "  createClient({ host: 'centralized-redis', port: 6379, password: '$REDIS_PASSWORD' })"
echo ""
echo "Python (redis-py):"
echo "  redis.Redis(host='centralized-redis', port=6379, password='$REDIS_PASSWORD', decode_responses=True)"
echo ""
echo "Redis CLI (from host):"
echo "  redis-cli -h localhost -p 6379 -a $REDIS_PASSWORD"
echo ""
echo "Redis CLI (from container):"
echo "  docker exec -it $CONTAINER_NAME redis-cli -a $REDIS_PASSWORD"
