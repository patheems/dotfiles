# Modular Monolith Structure

Contents:
- Module = business capability, not technical layer
- Ownership rules
- Enforcing boundaries with architecture tests
- The extraction path (only when a driver from the SKILL.md list applies)
- Practicing the exit path without taking it

## Module = business capability, not technical layer

Wrong axis: `Controllers/`, `Services/`, `Repositories/` at the top level, with every
feature's code scattered across all three.

Right axis: one folder (and, ideally, one `csproj`) per business capability —
`Catalog/`, `Ordering/`, `Payments/` — and *inside* each module, the module's own
internal layering (Domain / Application / Infrastructure) if it needs one. A small
module doesn't need internal layers at all.

```
src/
├── Modules/
│   ├── Catalog/
│   │   ├── Catalog.Domain/
│   │   ├── Catalog.Application/
│   │   ├── Catalog.Infrastructure/     # owns its own schema/tables
│   │   └── Catalog.Api/                # module's own endpoint group, mapped into the host
│   ├── Ordering/
│   │   └── ... (same shape)
│   └── Payments/
│       └── ... (same shape)
└── Host/                                # composition root: Program.cs wires up all modules
```

Each module is a vertical slice of the whole system. The host project (or, in a
single-project setup, the composition-root layer) is thin: it wires DI, maps each
module's endpoints, and does not contain business logic itself.

## Ownership rules

- **Data ownership**: a module's tables are only ever read/written by that module's
  own infrastructure code. No foreign keys from one module's table into another
  module's table. If Catalog needs to know an Order exists, it gets that through an
  event or an internal API call — never a join across module schemas.
- **No shared domain types.** Two modules that both have a "Customer" concept each
  own their own `Customer` model, scoped to what that module actually needs. Resist
  the urge to build one canonical shared `Customer` entity referenced everywhere —
  that's exactly the coupling that makes extraction later impossible.
- **Communication only through a contract**: an internal API (a C# interface
  registered in DI, or an in-process HTTP-shaped call) for synchronous needs, or an
  integration event for anything else. Never `using Catalog.Infrastructure` from
  inside the Ordering module.

## Enforcing boundaries with architecture tests

A rule that lives only in a wiki gets violated within a sprint. Enforce module
boundaries with a build-breaking test, using `NetArchTest` (or `ArchUnitNET`):

```csharp
[Fact]
public void Ordering_Should_Not_Reference_Catalog_Infrastructure()
{
    var result = Types.InAssembly(typeof(OrderingAssemblyMarker).Assembly)
        .That().ResideInNamespace("Ordering")
        .ShouldNot().HaveDependencyOn("Catalog.Infrastructure")
        .GetResult();

    result.IsSuccessful.Should().BeTrue();
}

[Fact]
public void Domain_Should_Not_Depend_On_Infrastructure()
{
    var result = Types.InAssembly(typeof(CatalogAssemblyMarker).Assembly)
        .That().ResideInNamespace("Catalog.Domain")
        .ShouldNot().HaveDependencyOn("Catalog.Infrastructure")
        .GetResult();

    result.IsSuccessful.Should().BeTrue();
}
```

Run these in CI on every PR. This is what turns "modular monolith" from an aspiration
into a guarantee — without it, a modular monolith drifts into "a monolith with
folders" within a few months, indistinguishable from the thing you were trying to
avoid.

## The extraction path (only when a driver from the SKILL.md list applies)

Because modules already communicate through explicit contracts and own their own
data, extracting one into a standalone service is mechanical, not a rewrite:

1. Move the module's project(s) into their own solution/repo with their own
   deployment pipeline.
2. Give the extracted service its own database — if it was already schema-isolated,
   this is a data migration, not a redesign.
3. Swap in-process event dispatch for the message broker (RabbitMQ, Azure Service
   Bus, SQS/SNS) — the outbox pattern (see `messaging-and-consistency.md`) means this
   swap doesn't change the reliability guarantees, just the transport.
4. Put an API gateway (YARP) in front so existing callers don't need to know the
   module moved — see `resilience-observability-gateway.md`.
5. Replace any remaining in-process synchronous calls into the module with HTTP/gRPC
   calls wrapped in a resilience pipeline (retries, timeout, circuit breaker).

Do this for one module at a time, driven by an actual need — not preemptively for
every module "just in case."

## Practicing the exit path without taking it

Worth doing even if you never actually extract anything: periodically pick one module
and sketch what steps 1–5 above would look like for it. If the answer is "we'd have
to untangle a dozen direct references first," that's a signal the module's
boundaries have eroded — fix that now, while it's still cheap, rather than
discovering it under pressure during a real extraction.
