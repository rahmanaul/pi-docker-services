# ADR 0005: Centralized AI Gateway

## Status
Accepted

## Context
Both hosted apps and local dev tools need LLM features. Calling providers directly means each consumer manages its own provider API keys, each is throttled by individual free-tier rate limits, and there is no shared view of token spend. This runs against the same resource-frugality constraints that drove ADR 0001 (single Raspberry Pi 4B, 8GB).

OmniRoute was chosen specifically because it pools free AI tiers into a single local endpoint with automatic fallback: developers stop hitting rate limits, token costs drop, and one provider's quota exhaustion spills over to another provider instead of failing the request.

## Decision
Deploy a **single OmniRoute instance** as the shared **AI Gateway** (see CONTEXT.md):

- All apps and dev tools speak one OpenAI-compatible endpoint instead of provider-specific APIs.
- **Provider credentials are held centrally** in the gateway's data volume (centralized credential custody) — consumers hold none.
- Routing and fallback rules live in the gateway, so swapping or adding providers requires no app changes.

### Access model
- Reachable by any container on `services-network` (container-to-container).
- Host port is bound on the LAN; remote access from off-site is via Tailscale tunnel.
- **Client auth (preferred):** per-consumer API keys where OmniRoute supports them, giving a revoke-switch and usage trail per consumer.
- **Fallback if client auth is unavailable:** convention over enforcement, per the ADR 0003 precedent — but note the stakes are higher: Redis cross-access leaks *data*; AI Gateway cross-access burns *quota and money*.

## Consequences

### Positive
- Free-tier pooling with automatic fallback absorbs rate limits — the primary motivation
- Swapping providers is a gateway-side change, invisible to apps
- Central view of token usage and spend
- One credential store to secure and back up instead of N

### Negative
- **Single point of failure for all AI features** — gateway down means every app's AI features and all dev tools fail simultaneously
- **Spend authority is concentrated and shared** — any container on `services-network` can consume the shared provider pool; one buggy app can exhaust quotas for everyone
- **Credential concentration** — compromise of the gateway's data volume compromises every provider account it holds

### Mitigation
- Per-consumer API keys (revoke switch for rogue consumers) once available
- Trusted single-user environment, same trust model as ADR 0003
- Container restart policy; monitoring coverage (see ADR 0002 stack)
- Gateway data volume holds provider credentials — treat its backup/restore with the same care as Postgres credentials

## Alternatives Considered
- **Per-app provider keys, direct provider calls**: Rejected — N× credential management, no free-tier pooling, per-app rate limits, no central spend view
- **Per-app gateway instances**: Rejected — memory bloat on constrained hardware, fragments the pooled quotas the gateway exists to share
- **Other gateways (LiteLLM, Portkey)**: OmniRoute preferred for first-class free-tier pooling
