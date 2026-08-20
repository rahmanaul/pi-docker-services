# ADR 0003: Redis Isolation via Key Prefixing Convention

## Status
Accepted

## Context
Redis does not have built-in database isolation like PostgreSQL. Multiple applications sharing a single Redis instance can access each other's data. Need a strategy to separate app data without running multiple Redis instances.

## Decision
Use **convention-based key prefixing** — each application prefixes its keys with its app name.

### Convention
- App A uses: `appa:*` (e.g., `appa:session:123`, `appa:cache:foo`)
- App B uses: `appb:*` (e.g., `appb:queue:jobs`, `appb:cache:bar`)

### Enforcement
- **No technical barrier** — apps can still access other apps' keys
- Relies on developer discipline
- Suitable for trusted/self-hosted environment

## Why Not Alternatives?

| Alternative | Reason Rejected |
|-------------|-----------------|
| Redis ACLs with pattern restrictions | Adds complexity; requires user management; patterns can be bypassed |
| Separate Redis instances | Defeats centralization goal; resource bloat |
| Redis multiple databases (SELECT 0,1,2...) | Deprecated in Redis Cluster; no real isolation; same eviction policy |

## Consequences

### Positive
- Zero overhead
- Simple to understand and implement
- Works with all Redis clients
- Easy to migrate data (just rename keys)

### Negative
- No enforcement mechanism
- Compromised app can access all data
- Potential for key collisions if convention not followed
- No per-app eviction policies

## When to Revisit
If hosting untrusted third-party apps or requiring strict multi-tenancy, consider Redis ACLs or separate instances.
