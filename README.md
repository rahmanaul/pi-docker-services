# Centralized Docker Containers

Shared services for Raspberry Pi applications. Instead of each app running its own PostgreSQL and Redis, use these centralized instances to save resources.

## Structure

```
/home/auliarahman/docker-containers/
├── postgres/          # Centralized PostgreSQL 16
├── redis/             # Centralized Redis 7
├── cloudflared/        # Cloudflare Tunnel for secure remote access
├── omniroute/         # OmniRoute AI Gateway (shared LLM routing)
├── monitoring/        # Prometheus + Grafana + exporters
├── prometheus/         # Prometheus config and alerts
├── grafana/            # Grafana dashboards and provisioning
├── docs/
│   └── adr/           # Architecture Decision Records
├── CONTEXT.md         # Domain glossary
└── README.md          # This file
```

## Quick Start

### 1. Create shared network

```bash
docker network create services-network
```

### 2. Configure PostgreSQL

```bash
cd postgres
cp .env.example .env
# Edit .env with your credentials
docker compose up -d
```

### 3. Configure Redis

```bash
cd redis
cp .env.example .env
# Edit .env with your password
docker compose up -d
```

### 4. Configure Monitoring (optional)

```bash
cd monitoring
cp .env.example .env
# Edit .env - match POSTGRES/REDIS credentials to their respective .env files
docker compose up -d
```

Ports are bound to localhost on the Pi. Open a tunnel with `ssh -L 3000:localhost:3000 <user>@<pi-ip>`, then access Grafana at `http://localhost:3000` (admin / password from .env)

### 5. Configure Cloudflare Tunnel (optional)

```bash
cd cloudflared
cp .env.example .env
# Edit .env with your tunnel token
docker compose up -d
```

The tunnel connects to Cloudflare's edge and allows you to expose services securely without opening ports. Configure your tunnel routes in the Cloudflare Zero Trust dashboard.

### 6. Configure AI Gateway (needed by apps with AI features)

```bash
cd omniroute
cp .env.example .env
docker compose up -d
```

OmniRoute is the shared AI Gateway (see [ADR 0005](docs/adr/0005-centralized-ai-gateway.md)): one OpenAI-compatible endpoint that all apps and dev tools use for LLM features. Provider API keys and routing rules are configured in its dashboard — consumers hold no provider credentials. Off-site access is via Tailscale.

## Management Scripts

### PostgreSQL

```bash
cd postgres

# Create database and user for an app
./create-db.sh myapp

# List all databases
./list-dbs.sh

# Delete database and user
./delete-db.sh myapp

# Upgrade to new Postgres version
./upgrade.sh 17

# Restore from backup
./restore-from-backup.sh ./backups/pre-upgrade-20240606_120000
```

### Redis

```bash
cd redis

# Show connection info
./show-connection.sh
```

## Usage in Your Apps

### PostgreSQL Connection String

```
postgresql://USER:PASSWORD@localhost:5432/dbname
```

Or from another container on the same network:
```
postgresql://USER:PASSWORD@centralized-postgres:5432/dbname
```

### Redis Connection

```javascript
// Node.js example
const redis = createClient({
  host: 'centralized-redis',
  port: 6379,
  password: 'your-password'
});
```

### AI Gateway Connection

OpenAI-compatible endpoint — point any OpenAI client at the base URL:

```
# From another container on services-network
http://omniroute:20128/v1

# From host (or through an SSH tunnel)
http://localhost:20128/v1
```

Provider credentials live only in the gateway. If client API keys are enabled in the OmniRoute dashboard, give each consumer its own key (revocable, with a per-key usage trail).

## Monitoring & Alerts

Grafana comes pre-configured with:

- **System Overview**: CPU, memory, disk, temperature
- **Container Stats**: Per-container resource usage
- **PostgreSQL**: Connections, queries, cache hits
- **Redis**: Keys, memory, hit rate

Alerts trigger when:
- Container goes down
- CPU temperature > 75°C
- Disk space < 10%
- Memory usage > 90%
- Database connections high

Access dashboards at `http://localhost:3000` through the SSH tunnel above

## Resource Limits (Raspberry Pi 4B 8GB)

| Service | CPU Limit | Memory Limit |
|---------|-----------|--------------|
| Postgres | 2 cores | 1GB |
| Redis | 1 core | 256MB |
| OmniRoute | 1 core | 256MB |
| Prometheus | - | ~500MB |
| Grafana | - | ~200MB |
| Exporters | - | ~150MB |

Total: ~2.25GB RAM reserved for infrastructure, ~5.75GB available for your apps.

## Documentation

- **[CONTEXT.md](CONTEXT.md)** — Domain glossary and terminology
- **[Architecture Decision Records](docs/adr/)** — Why we made these architectural choices
  - [0001: Centralized Services](docs/adr/0001-centralized-services.md)
  - [0002: Monitoring & Alerting](docs/adr/0002-monitoring-and-alerting.md)
  - [0003: Redis Isolation](docs/adr/0003-redis-isolation-strategy.md)
  - [0004: Connection Pooling](docs/adr/0004-connection-pooling-strategy.md)
  - [0005: Centralized AI Gateway](docs/adr/0005-centralized-ai-gateway.md)
