# ADR 0002: Monitoring and Alerting Strategy

## Status
Accepted

## Context
Need visibility into infrastructure health and performance on Raspberry Pi. Want to be proactively alerted when things go wrong without running resource-intensive monitoring tools.

## Decision
Deploy **Prometheus + Grafana + Alertmanager** with lightweight exporters and email alerts via Resend API.

### Stack Components
- **Prometheus**: Metrics collection and storage
- **Grafana**: Dashboards and visualization
- **Alertmanager**: Alert routing and deduplication
- **cAdvisor**: Container metrics (CPU, memory, disk, network per container)
- **Node Exporter**: Pi hardware metrics (CPU temp, disk I/O, RAM)
- **Postgres Exporter**: Database metrics (connections, queries, cache hits)
- **Redis Exporter**: Redis metrics (keys, memory, hit rate)
- **Resend Webhook**: Email delivery via API

### Alert Configuration
- **Critical alerts**: Repeat every 5 minutes
  - Container down (`up == 0`)
  - Postgres down (`pg_up == 0`)
  - Redis down (`redis_up == 0`)
  - CPU temperature > 75°C
  - Disk space < 10%

- **Warning alerts**: Repeat every 1 hour
  - Postgres connections > 80
  - Redis memory > 90%
  - Memory usage > 90%

### Resource Allocation
- Prometheus: ~500MB RAM
- Grafana: ~200MB RAM
- All exporters: ~150MB RAM
- Total: ~850MB RAM

## Consequences

### Positive
- Full observability without external dependencies
- Proactive alerting to email
- Pre-configured dashboards for system, Redis, and Postgres
- Metrics retention configurable (default 15 days)

### Negative
- Additional memory overhead (~850MB)
- Another service to maintain
- Alert delivery depends on external API (Resend)

## Alternatives Considered
- **Netdata**: Rejected due to higher resource usage
- **Uptime Kuma**: Too focused on uptime, lacks deep metrics
- **No monitoring**: Unacceptable for production use
