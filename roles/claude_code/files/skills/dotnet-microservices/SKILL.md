---
name: dotnet-microservices
description: >
  Architecture-level guidance for splitting a .NET Core system into modules or
  services: when (and when not) to reach for microservices, module boundaries inside
  a modular monolith, domain vs. integration events, the outbox/inbox pattern for
  reliable messaging, the saga pattern for distributed transactions, resilience
  (retries/circuit breakers/timeouts), an API gateway, and observability across
  services. Grounded in the modular-monolith-first approach widely taught for .NET
  (Milan Jovanović's Modular Monolith / microservices-extraction material).

  Use this skill whenever the user is: deciding between a monolith and microservices,
  designing module/service boundaries, asking how services should talk to each other,
  handling a distributed transaction or eventual consistency problem, adding a message
  broker or an API gateway, or asking "should this be its own service?" — even if
  phrased as "how do I split this up" or "we're thinking about microservices". For
  writing the code inside a single API (handlers, entities, EF Core, endpoints), use
  the dotnet-api skill — this skill is about the seams between deployables, not the
  code within one.
---

# .NET Microservices & Modular Architecture

## The core decision: don't start with microservices

The default recommendation — and the one most consistently taught for .NET systems —
is: **build a modular monolith first, extract services only when a concrete driver
forces it.** Microservices solve organizational and independent-scaling problems;
they cost you distributed transactions, network failure modes, duplicated
infrastructure, and operational overhead. Most teams don't have the first problem
badly enough to justify paying the second cost on day one.

A **modular monolith** is a single deployable application organized into well-defined,
loosely coupled modules, where each module owns its own data, its own domain model,
and communicates with other modules only through explicit APIs or events — never by
reaching into another module's tables or internals directly. One deployment, one
database connection, one transaction boundary, but real internal boundaries enforced
by tooling, not convention.

**Concrete drivers that justify extracting a module into its own service:**
- A module needs to scale independently at a different rate than the rest (e.g. an image-processing module under 100x the load of the rest of the app)
- A module needs a different technology/runtime the host can't accommodate
- A module is owned by a genuinely separate team that needs an independent deploy cadence
- A module has materially different reliability/compliance requirements

**Not a driver on its own:** "microservices are the modern way to build things," a
module feeling big, or wanting service-level ownership without an organizational
reason for it. If none of the concrete drivers apply, stay in the modular monolith —
see `references/modular-monolith.md` for how to draw and enforce the boundaries so
that extraction, if it ever happens, is mechanical rather than a rewrite.

---

## Design with the exit path in mind

Even when staying a monolith, design as if a module might be extracted later:

- Module boundaries = eventual service boundaries. Draw them around business
  capabilities (Catalog, Ordering, Payments), not technical layers.
- Cross-module communication goes through the same shape it would use across a
  network: an explicit contract (an internal API, or an event), never a shared
  DbContext or a direct reference to another module's entities.
- Each module owns its own schema (or, at minimum, its own tables with no foreign
  keys into another module's tables) even inside one physical database.
- Publish integration events for state changes other modules care about, via the
  outbox pattern (below), even while everything is in-process. This is what makes
  swapping "in-process event dispatch" for "message broker" a configuration change
  instead of a redesign when a module actually gets extracted.

Full guidance on module structure and enforcing it with architecture tests →
`references/modular-monolith.md`.

---

## Cross-service / cross-module communication

**Prefer asynchronous messaging over synchronous calls** between modules or services
whenever the caller doesn't need an immediate response. Async messaging decouples
availability — the sender doesn't fail because the receiver is down — and scales
better under load. Reserve synchronous HTTP/gRPC calls for genuine request/response
needs where the caller needs the answer before it can proceed.

Every synchronous cross-service call needs resilience (retries, timeouts, circuit
breaker) because it introduces a whole new failure mode that didn't exist as an
in-process method call → `references/resilience-observability-gateway.md`.

For anything that changes state across module/service boundaries and must not be
lost, use the transactional outbox (and inbox, on the consuming side) rather than
"just publish after save" → `references/messaging-and-consistency.md`.

For a business process that spans multiple services and must stay consistent without
a distributed transaction, use the **saga pattern** (orchestrated, with compensating
actions per step) rather than a two-phase commit → same reference file.

---

## Quick reference: which reference file

| Question | File |
|---|---|
| How do I structure modules / enforce boundaries / know when to extract? | `references/modular-monolith.md` |
| How do domain events differ from integration events? What's the outbox/inbox pattern? How do I handle a multi-step distributed operation? | `references/messaging-and-consistency.md` |
| How do I make a cross-service call resilient? What does an API gateway do for me? How do I trace a request across services? | `references/resilience-observability-gateway.md` |

---

## Testing across boundaries

- **Unit test** domain logic (aggregates, domain services) in complete isolation — no DB, no broker.
- **Integration test** each module/service against real dependencies using [Testcontainers](https://testcontainers.com/) (real Postgres, real RabbitMQ) instead of mocking the database or broker — a passing test against an in-memory fake that doesn't enforce the same constraints as production is a false signal.
- **Architecture test** the module boundaries themselves (e.g. with `NetArchTest` or `ArchUnitNET`) so that a forbidden reference between modules fails the build instead of being caught in review, if at all. See `references/modular-monolith.md`.
- Contract-test integration events: a consumer pinned to an event shape should fail CI if the producer changes it in a breaking (non-additive) way.

---

## Related

- `dotnet-api` — the code-level standards (CQRS, Result pattern, EF Core, Minimal APIs) for what runs *inside* one module or service.
