# CONTEXT

## Glossary

### Centralized Services
Shared infrastructure containers that multiple applications connect to, reducing resource duplication. Currently:
- **Centralized Postgres**: PostgreSQL 16, default database service
- **Centralized Redis**: Redis 7, default caching service
- **Cloudflare Tunnel**: Secure remote access tunnel to Cloudflare Zero Trust
- **AI Gateway**: OmniRoute — shared LLM routing (see **AI Gateway**)

### AI Gateway
The shared entry point for all AI features (**OmniRoute**). Apps and dev tools speak one OpenAI-compatible protocol to it; it holds the provider credentials and routing rules. Unlike other centralized services, which hold *data*, the AI Gateway holds **spend authority** — everything connected to it draws from the same pool of provider credits.

### Service Isolation Strategy
Each app gets:
- **Separate database**: One Postgres database per app (`app1_db`, `app2_db`)
- **Separate user**: One Postgres user per app with credentials restricted to its database

This provides security boundaries — if one app is compromised, the attacker only gets access to that app's data, not all apps.

### App Wins Rule
Centralized services are the **default**, not a requirement. If an app requires a different database version or cannot work with the centralized service, it may run its own instance. Centralization aims to *reduce* bloat, not block necessary functionality.

### Service Types
- **First-party apps**: Services you're building yourself (Node.js, Python, Go, etc.)
- **Third-party apps**: Self-hosted software (Nextcloud, Gitea, Home Assistant, etc.)

### Key Prefixing Convention
Redis isolation uses **convention over enforcement**. Each app prefixes its keys (`app1:*`, `app2:*`) but there's no technical barrier preventing apps from accessing each other's keys. This is a lightweight approach suitable for trusted environments.

### Connection Pooling Strategy
Apps handle their own connection pooling (via ORMs, clients, or app-level pools). A centralized PgBouncer is **not** used by default to avoid adding infrastructure bloat. Add PgBouncer only when Postgres connection limits become a bottleneck (error: "remaining connection slots are reserved").

### Redis Persistence
Redis uses AOF (Append-Only File) with `everysec` fsync to balance durability and performance. Critical data like job queues or session state will survive crashes with at most 1 second of data loss.

### Monitoring & Alerting
Centralized observability stack: Prometheus (metrics storage), Alertmanager (alert routing), Grafana (dashboards). Email alerts via Resend API. Critical alerts repeat every 5 minutes, warnings every hour.
