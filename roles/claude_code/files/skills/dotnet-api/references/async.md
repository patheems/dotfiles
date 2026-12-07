# Async & Concurrency Patterns for .NET 10

Contents:
- Cancellation Token Propagation
- `IAsyncEnumerable<T>` — Streaming Results
- `Task.WhenEach` (.NET 9+)
- `Channel<T>` — Producer/Consumer Pipelines
- `TimeProvider` — Testable Time
- Parallel Fan-Out with `Parallel.ForEachAsync`
- `ConfigureAwait(false)` in Library Code
- `ValueTask<T>` — Avoiding Allocations on Hot Paths
- Avoiding Common Async Mistakes

## Cancellation Token Propagation

Every async method must accept and propagate `CancellationToken`. Don't swallow it or create new tokens unless you have a specific reason (e.g., graceful shutdown with a timeout).

```csharp
public async Task<Result<ProductDto>> HandleAsync(GetProductQuery query, CancellationToken ct)
{
    var product = await context.Products
        .AsNoTracking()
        .Where(p => p.Id == productId)
        .Select(ProductDtoProjection.ToDto)
        .FirstOrDefaultAsync(ct);  // ct goes here
    return ...;
}

// Don't do this unless you truly need fire-and-forget with cleanup
_ = Task.Run(() => DoSomething(), CancellationToken.None);
```

---

## `IAsyncEnumerable<T>` — Streaming Results

Use when the full result set would be large and the caller can process items incrementally.

```csharp
public sealed class StreamProductsQueryHandler(IApplicationDbContext context)
    : IQueryHandler<StreamProductsQuery, IAsyncEnumerable<ProductDto>>
{
    public IAsyncEnumerable<ProductDto> HandleAsync(StreamProductsQuery query, CancellationToken ct) =>
        context.Products
            .AsNoTracking()
            .Select(ProductDtoProjection.ToDto)
            .AsAsyncEnumerable()
            .WithCancellation(ct);
}

// Minimal API endpoint — ASP.NET Core streams automatically
private static async IAsyncEnumerable<ProductDto> StreamProducts(
    ICommandQueryDispatcher dispatcher,
    [EnumeratorCancellation] CancellationToken ct)
{
    var stream = await dispatcher.QueryAsync<StreamProductsQuery, IAsyncEnumerable<ProductDto>>(new(), ct);
    await foreach (var product in stream.WithCancellation(ct))
        yield return product;
}
```

---

## `Task.WhenEach` (.NET 9+)

Processes tasks as they complete rather than waiting for all to finish. Useful for fan-out operations where you want to handle each result immediately.

```csharp
// Before (WhenAll waits for all, then processes all)
var results = await Task.WhenAll(tasks);

// After — handle each result as it arrives
await foreach (var task in Task.WhenEach(tasks))
{
    var result = await task;
    if (result.IsFailure)
        logger.LogWarning("Sub-task failed: {Error}", result.Error.Code);
}
```

---

## `Channel<T>` — Producer/Consumer Pipelines

Use for bounded work queues, background processing pipelines, or decoupling ingestion from processing.

```csharp
var channel = Channel.CreateBounded<ProductEvent>(new BoundedChannelOptions(500)
{
    FullMode = BoundedChannelFullMode.Wait
});

// Producer
await channel.Writer.WriteAsync(new ProductEvent(productId, EventType.Created), ct);
channel.Writer.Complete();

// Consumer (e.g., a hosted service)
await foreach (var evt in channel.Reader.ReadAllAsync(ct))
{
    await processor.ProcessAsync(evt, ct);
}
```

For cross-process/cross-service pipelines rather than in-process ones, use a real
message broker — see `dotnet-microservices` → `references/messaging-and-consistency.md`.

---

## `TimeProvider` — Testable Time

Never call `DateTime.UtcNow` or `DateTimeOffset.UtcNow` directly. Inject `TimeProvider` so tests can control time.

```csharp
public sealed class CreateProductCommandHandler(IApplicationDbContext context, TimeProvider time)
    : ICommandHandler<CreateProductCommand, Result<Guid>>
{
    public async Task<Result<Guid>> HandleAsync(CreateProductCommand command, CancellationToken ct)
    {
        var now = time.GetUtcNow();
        // use `now` for timestamps
    }
}

// DI registration
services.AddSingleton(TimeProvider.System);

// In tests
var fakeTime = new FakeTimeProvider(new DateTimeOffset(2025, 1, 1, 0, 0, 0, TimeSpan.Zero));
services.AddSingleton<TimeProvider>(fakeTime);
fakeTime.Advance(TimeSpan.FromHours(1));
```

---

## Parallel Fan-Out with `Parallel.ForEachAsync`

When processing a batch of independent async operations with bounded concurrency.

```csharp
await Parallel.ForEachAsync(
    productIds,
    new ParallelOptions { MaxDegreeOfParallelism = 8, CancellationToken = ct },
    async (id, token) =>
    {
        var result = await processor.ProcessAsync(id, token);
        if (result.IsFailure)
            logger.LogWarning("Failed {Id}: {Error}", id, result.Error.Code);
    });
```

---

## `ConfigureAwait(false)` in Library Code

In shared library and infrastructure code, use `ConfigureAwait(false)` to avoid deadlocks in synchronization-context environments and reduce scheduling overhead.

```csharp
var product = await context.Products.FindAsync(id).ConfigureAwait(false);

// In application handlers, ASP.NET Core has no sync context — optional but not harmful
await context.SaveChangesAsync(ct).ConfigureAwait(false);
```

---

## `ValueTask<T>` — Avoiding Allocations on Hot Paths

Use `ValueTask<T>` instead of `Task<T>` when the synchronous-completion path is common. Don't use it by default — only when profiling shows `Task` allocation is a hot spot.

```csharp
public ValueTask<bool> ExistsAsync(ProductId id, CancellationToken ct)
{
    if (_cache.TryGetValue(id, out _))
        return ValueTask.FromResult(true);

    return FetchFromDbAsync(id, ct);
}

private async ValueTask<bool> FetchFromDbAsync(ProductId id, CancellationToken ct) =>
    await context.Products.AnyAsync(p => p.Id == id, ct);
```

---

## Avoiding Common Async Mistakes

| Mistake | Fix |
|---|---|
| `async void` method | Return `Task`; only `async void` for event handlers |
| `.Result` or `.Wait()` in async context | `await` instead — deadlock risk |
| `Task.Run` in a web handler | Just `await` the async API directly |
| Not propagating `CancellationToken` | Thread it through every async call |
| Creating `new CancellationTokenSource()` without disposal | `await using var cts = new CancellationTokenSource(timeout)` |
| Fire-and-forget without error handling | Use a background service or `Channel<T>` |
