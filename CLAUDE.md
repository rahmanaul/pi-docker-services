# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

This is a centralized Docker services repository for Raspberry Pi applications. Instead of each application running its own PostgreSQL and Redis instances, apps connect to these shared services to conserve resources on memory-constrained hardware.

## Architecture

### Shared Network
All services communicate via the external Docker network `services-network`. This network must be created before starting any services:

```bash
docker network create services-network
```

Apps connect to centralized services using their container names as hostnames:
- PostgreSQL: `centralized-postgres:5432`
- Redis: `centralized-redis:6379`
- AI Gateway: `omniroute:20128` (OpenAI-compatible `/v1` endpoint)

### AI Gateway

OmniRoute is the shared AI Gateway (ADR 0005): all apps and dev tools use its single OpenAI-compatible endpoint for LLM features. It holds the provider credentials and spend authority — any container on `services-network` can consume the shared provider pool, so prefer per-consumer client API keys if enabled. Off-site access is via Tailscale.

### Service Isolation Strategy

Each app gets its own database and user within the centralized PostgreSQL instance:
- Database: `<appname>_db`
- User: `<appname>_user`
- Password: Auto-generated unless specified

This provides security boundaries—if one app is compromised, the attacker only accesses that app's data, not all apps.

**App Wins Rule**: Centralized services are the default, not a requirement. If an app needs a different database version or cannot work with the centralized service, it may run its own instance.

### Redis Isolation

Redis uses **convention over enforcement** for isolation. Each app prefixes its keys (e.g., `app1:*`, `app2:*`), but there is no technical barrier preventing cross-app access. This is lightweight and suitable for trusted environments.

### Connection Pooling

Apps handle their own connection pooling (via ORMs, clients, or app-level pools). A centralized PgBouncer is **not** used by default—add it only when Postgres connection limits become a bottleneck.

## Directory Structure

```
postgres/          # PostgreSQL 16 service and management scripts
redis/             # Redis 7 with AOF persistence
cloudflared/       # Cloudflare Tunnel for remote access
omniroute/         # OmniRoute AI Gateway (shared LLM routing)
monitoring/        # Prometheus + Grafana + exporters
prometheus/        # Prometheus config and alert rules
grafana/           # Grafana dashboards and provisioning
docs/adr/          # Architecture Decision Records
```

## Common Commands

### PostgreSQL Management

```bash
cd postgres

# Create database and user for an app
./create-db.sh <app_name> [password]

# List all databases
./list-dbs.sh

# Delete database and user
./delete-db.sh <app_name>

# Upgrade to new Postgres version (handles backups)
./upgrade.sh <version>  # e.g., ./upgrade.sh 17

# Restore from backup
./restore-from-backup.sh ./backups/<backup-dir>
```

### Redis Management

```bash
cd redis

# Show connection info
./show-connection.sh
```

### Starting Services

Each service directory has its own `docker-compose.yml`. Start them individually:

```bash
cd <service>
cp .env.example .env
# Edit .env with your settings
docker compose up -d
```

**Important**: The `.env` files in `postgres/` and `redis/` contain credentials that must be duplicated in `monitoring/.env` for the exporters to work.

### Monitoring Stack

```bash
cd monitoring
docker compose up -d
```

Ports are bound to localhost on the Pi. Open a tunnel with `ssh -L 3000:localhost:3000 <user>@<pi-ip>`, then access Grafana at `http://localhost:3000` with credentials from `monitoring/.env`.

## Connection Strings

### PostgreSQL
From another container on `services-network`:
```
postgresql://<appname>_user:<password>@centralized-postgres:5432/<appname>_db
```

From host:
```
postgresql://<appname>_user:<password>@localhost:5432/<appname>_db
```

### Redis
From another container:
```
host: centralized-redis
port: 6379
password: <redis-password>
```

### AI Gateway (OmniRoute)
OpenAI-compatible base URL:
```
# From another container
http://omniroute:20128/v1
# From host
http://localhost:20128/v1
```

## Resource Limits (Raspberry Pi 4B 8GB)

| Service | CPU | Memory |
|---------|-----|--------|
| Postgres | 2 cores | 1GB |
| Redis | 1 core | 256MB |
| OmniRoute | 1 core | 256MB |
| Prometheus | - | ~500MB |
| Grafana | - | ~200MB |
| Exporters | - | ~150MB |

Total: ~2.25GB RAM reserved for infrastructure, ~5.75GB available for apps.

## Monitoring & Alerts

Alerts are defined in `prometheus/alerts/infrastructure.yml` and include:
- Container/service down (critical)
- CPU temperature > 75°C (warning)
- Disk space < 10% (critical)
- Memory usage > 90% (warning)
- PostgreSQL connections > 80 (warning)

Email alerts are sent via Resend API (configured in `monitoring/.env`).

## Backup Strategy

PostgreSQL backups are created automatically during upgrades. Manual backups can be taken using `pg_dump` from within the container.
