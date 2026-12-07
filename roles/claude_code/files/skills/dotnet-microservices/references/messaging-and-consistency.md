# Messaging, the Outbox/Inbox Pattern, and Distributed Consistency

Contents:
- Domain events vs. integration events — don't conflate them
- The Outbox Pattern — reliable "commit + publish"
- The Inbox Pattern — idempotent consumers
- The Saga Pattern — distributed transactions without 2PC
- Sync vs. async: the default rule

## Domain events vs. integration events — don't conflate them

| | Domain event | Integration event |
|---|---|---|
| Scope | Inside one module/service | Crosses module/service boundaries |
| Raised by | An aggregate, during a business operation | Published after the triggering transaction commits |
| Consumed by | In-process handlers, same transaction (usually) | Other modules/services, asynchronously |
| Shape | Can reference domain types freely | Must be a stable, versioned, serializable contract |

A domain event (`ProductPriceChanged`) is an internal detail of how a module
implements a side effect within itself. An integration event (`ProductPriceChangedV1`
as a message on a broker, or an event another module subscribes to in-process) is a
public contract other code depends on — treat changing its shape as a breaking change
requiring versioning, the same discipline you'd apply to a public API.

It's common (and fine) for a domain event handler, running after the triggering
`SaveChanges`, to be what turns a domain event into an integration event for
publication — just don't let the same type serve both purposes across a service
boundary.

## The Outbox Pattern — reliable "commit + publish"

**The problem it solves:** if you save to the database and then separately publish a
message, one of those two operations can succeed while the other fails (the process
crashes between them, the broker is briefly unreachable, etc.) — a dual-write
problem with no clean way to make it atomic across two different systems.

**The fix:** write the outgoing message to an `OutboxMessages` table *in the same
database transaction* as the business change. A separate background process then
reads unpublished outbox rows and publishes them to the broker, retrying on failure,
and marks them published once the broker acknowledges. The business transaction and
the "I need to tell the world about this" intent commit atomically, because they're
one transaction against one database.

```csharp
public sealed class OutboxMessage
{
    public Guid Id { get; init; }
    public string Type { get; init; } = null!;
    public string Content { get; init; } = null!;   // serialized event payload
    public DateTime OccurredOnUtc { get; init; }
    public DateTime? ProcessedOnUtc { get; set; }
    public string? Error { get; set; }
}
```

A `SaveChangesInterceptor` is a clean place to turn raised domain events into outbox
rows as part of the same `SaveChangesAsync` call that persists the business change:

```csharp
public sealed class OutboxInterceptor : SaveChangesInterceptor
{
    public override InterceptionResult<int> SavingChanges(DbContextEventData eventData, InterceptionResult<int> result)
    {
        var context = eventData.Context!;
        var domainEvents = context.ChangeTracker.Entries<IHasDomainEvents>()
            .SelectMany(e => e.Entity.DomainEvents)
            .ToList();

        var outboxMessages = domainEvents.Select(e => new OutboxMessage
        {
            Id = Guid.NewGuid(),
            Type = e.GetType().Name,
            Content = JsonSerializer.Serialize(e, e.GetType()),
            OccurredOnUtc = DateTime.UtcNow
        });

        context.Set<OutboxMessage>().AddRange(outboxMessages);
        return base.SavingChanges(eventData, result);
    }
}
```

A hosted background service (or a scheduled job) polls unpublished rows, publishes
each to the broker, and marks it processed:

```csharp
public sealed class OutboxProcessor(IServiceScopeFactory scopeFactory, IMessageBus bus) : BackgroundService
{
    protected override async Task ExecuteAsync(CancellationToken ct)
    {
        while (!ct.IsCancellationRequested)
        {
            using var scope = scopeFactory.CreateScope();
            var context = scope.ServiceProvider.GetRequiredService<ApplicationDbContext>();

            var pending = await context.Set<OutboxMessage>()
                .Where(m => m.ProcessedOnUtc == null)
                .OrderBy(m => m.OccurredOnUtc)
                .Take(20)
                .ToListAsync(ct);

            foreach (var message in pending)
            {
                try
                {
                    await bus.PublishAsync(message.Type, message.Content, ct);
                    message.ProcessedOnUtc = DateTime.UtcNow;
                }
                catch (Exception ex)
                {
                    message.Error = ex.Message;   // leave unprocessed — retried next poll
                }
            }

            await context.SaveChangesAsync(ct);
            await Task.Delay(TimeSpan.FromSeconds(5), ct);
        }
    }
}
```

This guarantees **at-least-once delivery** — a crash between "published" and
"marked processed" means the message goes out again next poll. That's a feature, not
a bug: it's strictly safer than at-most-once. It pushes the requirement onto the
consumer side.

## The Inbox Pattern — idempotent consumers

Because the outbox guarantees at-least-once, not exactly-once, every consumer must
tolerate (and ideally short-circuit) redundant delivery. The inbox pattern is the
mirror image: record each processed message's ID in an `InboxMessages` table inside
the *same transaction* as the side effect it triggers, and check that table before
processing.

```csharp
public async Task HandleAsync(ProductPriceChangedV1 message, CancellationToken ct)
{
    if (await context.Set<InboxMessage>().AnyAsync(m => m.Id == message.MessageId, ct))
        return; // already processed — duplicate delivery, no-op

    // ... apply the side effect ...

    context.Set<InboxMessage>().Add(new InboxMessage { Id = message.MessageId, ProcessedOnUtc = DateTime.UtcNow });
    await context.SaveChangesAsync(ct);
}
```

Without an inbox (or equivalent idempotency key check), a redelivered "payment
captured" event double-charges, or a redelivered "stock reserved" event double-
decrements inventory. Idempotency isn't optional once you're on at-least-once
messaging — it's the other half of the guarantee.

## The Saga Pattern — distributed transactions without 2PC

When a business process spans multiple modules/services and must end up consistent,
you have two options:

- **Two-phase commit (2PC)** — gives you atomicity, but it's a performance
  bottleneck, doesn't play well with message brokers, and a participant crash mid-
  commit can leave the whole transaction blocked. Avoid it for this.
- **Saga (eventual consistency via compensating actions)** — the recommended default.
  Each step is a local transaction in one service; if a later step fails, previously
  completed steps are undone by explicit compensating actions, not a rollback. No
  distributed locks, no deadlocks, scales horizontally — at the cost of a more
  complex programming model, since every step needs a compensating action defined.

**Prefer orchestration over choreography** once a saga has more than two or three
steps: a single orchestrator (a state machine) issues commands to each participant
and reacts to their results, rather than each service reacting to the previous
service's event and the overall flow being implicit across N services' code. Pure
choreography (each service just publishes/reacts to events with no central
coordinator) is fine for two steps; past that, "what's the actual order of
operations for this process?" becomes something you can only answer by tracing
events through every service's code, which is a debugging tax you pay on every
incident.

```csharp
public sealed class OrderFulfillmentSaga :
    IStateMachine, // e.g. MassTransit's saga state machine, or a hand-rolled equivalent
    ISagaHandler<OrderPlaced>,
    ISagaHandler<PaymentCaptured>,
    ISagaHandler<PaymentFailed>,
    ISagaHandler<StockReserved>,
    ISagaHandler<StockReservationFailed>
{
    // OrderPlaced      -> command: CapturePayment
    // PaymentCaptured  -> command: ReserveStock
    // PaymentFailed    -> compensate: MarkOrderFailed
    // StockReserved    -> command: ConfirmOrder
    // StockReservationFailed -> compensate: RefundPayment, MarkOrderFailed
}
```

A library like MassTransit provides saga state-machine support (persisted state,
timeout handling, retries) rather than hand-rolling the persistence and timeout
bookkeeping yourself — worth adopting once you have more than one saga in the system.

## Sync vs. async: the default rule

- **Command that must be acknowledged before the caller proceeds** (checkout needs to
  know payment succeeded before showing a confirmation) → synchronous call, wrapped
  in resilience (see `resilience-observability-gateway.md`).
- **Everything else — "tell other parts of the system this happened"** → publish an
  integration event via the outbox and let consumers react asynchronously.

Defaulting to synchronous calls between services because it's easier to reason about
linearly is the single most common cause of a distributed system that's slower and
less available than the monolith it replaced — every synchronous hop multiplies the
whole chain's failure probability and adds its latency to the critical path.
