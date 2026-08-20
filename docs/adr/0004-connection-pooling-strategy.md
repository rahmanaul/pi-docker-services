# ADR 0004: App-Side Connection Pooling

## Status
Accepted

## Context
Postgres connections consume resources (~10-20MB per connection). With multiple apps, could exhaust connection limits. Need a pooling strategy.

## Decision
**No centralized PgBouncer**. Each application handles its own connection pooling via ORM or client libraries.

### Rationale
- Modern ORMs and clients have built-in pooling (Node.js `pg`, Python SQLAlchemy, Go pgx, etc.)
- PgBouncer adds ~10-20MB overhead plus complexity
- On Pi 4B 8GB, Postgres default limit of 100 connections is sufficient
- Simple setup with fewer moving parts

### When to Add PgBouncer
- Error: `remaining connection slots are reserved`
- Connection count consistently > 80
- Need transaction pooling mode

## Connection Limits

| Setting | Value |
|---------|-------|
| Postgres max_connections | 100 (default) |
| Per-app recommended pool | 10-20 connections |
| Total apps supported | ~5-10 apps with headroom |

## Consequences

### Positive
- Simpler architecture
- Fewer containers to manage
- Apps have control over their pool behavior

### Negative
- No centralized connection management
- Each app must be configured properly
- Wasteful if apps don't implement pooling correctly

## Implementation Notes
First-party apps should use connection pooling:
- **Node.js**: Use `pg` with `pool: { max: 10 }`
- **Python**: SQLAlchemy with `pool_size=10`
- **Go**: pgx with `MaxConns: 10`

Third-party apps typically handle this internally.
