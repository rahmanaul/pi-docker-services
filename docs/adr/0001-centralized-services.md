# ADR 0001: Centralized PostgreSQL and Redis Services

## Status
Accepted

## Context
Running multiple applications on a Raspberry Pi 4B with 8GB RAM. Each application potentially running its own PostgreSQL and Redis containers would lead to:
- Significant memory bloat (each Postgres ~200-500MB, each Redis ~50-100MB)
- Increased management overhead
- Resource contention on a constrained device

## Decision
Deploy **single centralized instances** of PostgreSQL 16 and Redis 7 that all applications share.

### Postgres Configuration
- **Image**: `postgres:16-alpine`
- **Memory limit**: 1GB
- **CPU limit**: 2 cores
- **Isolation**: Separate database and user per app
- **Network**: Shared `services-network` Docker network

### Redis Configuration
- **Image**: `redis:7-alpine`
- **Memory limit**: 256MB
- **CPU limit**: 1 core
- **Maxmemory**: 128MB with `allkeys-lru` eviction
- **Persistence**: AOF with `everysec` fsync
- **Network**: Shared `services-network` Docker network

## Consequences

### Positive
- Reduced memory footprint (~1.5GB total vs potentially 4-8GB with separate instances)
- Simplified backups (single Postgres volume)
- Centralized management and monitoring
- Services accessible via container names on Docker network

### Negative
- **Single point of failure**: If Postgres or Redis goes down, all dependent apps fail
- **Version coupling**: Apps requiring different database versions must run their own instances
- **Resource contention**: All apps share the same CPU/memory limits

### Mitigation
- Health checks configured for both services
- Helper scripts for database/user lifecycle management
- "App wins rule" allows exceptions when needed
- Monitoring and alerting via Prometheus/Grafana

## Alternatives Considered
- **Separate containers per app**: Rejected due to resource constraints
- **Kubernetes operator**: Rejected as overkill for single Pi setup
