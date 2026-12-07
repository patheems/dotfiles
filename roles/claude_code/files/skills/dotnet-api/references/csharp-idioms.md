# C# 14 Feature Reference

Contents:
- `field` Keyword — Semi-Auto Properties
- Extension Members (C# 14)
- `params` Collections (C# 13+)
- Null-Conditional Assignment (C# 14)
- Primary Constructors (C# 12+)
- Collection Expressions (C# 12+)
- `System.Threading.Lock` (C# 13 / .NET 9+)
- Pattern Matching Improvements (C# 11–14)
- Partial Properties (C# 13+)
- `allows ref struct` Constraint (C# 13+)

## `field` Keyword — Semi-Auto Properties

The `field` keyword refers to the compiler-generated backing field inside a property accessor without declaring it explicitly.

```csharp
// Good fit: normalization in entities
public string Name { get; private set => field = value.Trim(); }
public string? Slug { get; private set => field = value?.ToLowerInvariant(); }
public decimal Price { get; private set => field = Math.Max(0, value); }

// Multi-accessor
public string Code
{
    get => field.ToUpperInvariant();   // normalize on read
    private set => field = value.Trim();
}
```

**When to use:** Normalization/coercion that happens unconditionally. The `Create()` factory still handles validation (null-checks, business rules) — `field` is for transformations, not guards.

**When not to use:** Anything that could return an error or throw. Keep validation in `Create()` / mutation methods.

---

## Extension Members (C# 14)

Extension types let you attach methods, properties, and even static members to existing types, with full access to the extended type's public surface.

```csharp
extension ProductExtensions for Product
{
    public string DisplayName => $"{Name} ({Id.Value:N})";

    public static Result<Product> CreateWithDefaults() => Product.Create("Unnamed");
}

// Usage — called as if it were a member
var label = product.DisplayName;
```

**Use cases:**
- Read-only computed properties on entities that don't belong in the domain model
- Fluent builder helpers on DTOs
- Extension methods that previously lived in scattered static `FooExtensions` classes — this is why `ToHttpResult()` / `ToCreatedResult()` in `dispatcher-and-result.md` look like instance methods on `Result<T>`

---

## `params` Collections (C# 13+)

`params` now works with any collection type, not just arrays. Prefer `ReadOnlySpan<T>` for zero-allocation call sites.

```csharp
public Result CombineResults(params ReadOnlySpan<Result> results)
{
    foreach (var r in results)
        if (r.IsFailure) return r;
    return Result.Success();
}
```

---

## Null-Conditional Assignment (C# 14)

```csharp
// Before
if (product != null) product.Name = newName;

// After
product?.Name = newName;
product?.ExternalRef ??= GenerateRef();
```

---

## Primary Constructors (C# 12+)

All handlers, validators, and services should use primary constructors. The constructor parameters are in scope throughout the class body — no need for fields unless you need to mutate the captured value.

```csharp
public sealed class ProductService(IApplicationDbContext context, ILogger<ProductService> logger)
{
    public async Task<Result<Guid>> CreateAsync(string name, CancellationToken ct)
    {
        logger.LogInformation("Creating product {Name}", name);
        // ...
    }
}
```

**Note on `sealed`:** Always `sealed` on handlers, validators, and services. This allows the JIT to devirtualize method calls, which measurably improves throughput in hot paths.

---

## Collection Expressions (C# 12+)

```csharp
string[] featureFlags = ["feature-a", "feature-b"];
List<Error> errors = [];
ImmutableArray<int> ids = [1, 2, 3];

var all = [..existing, newItem];
var combined = [..listA, ..listB];

dispatcher.DispatchBatch([cmd1, cmd2, cmd3]);
```

---

## `System.Threading.Lock` (C# 13 / .NET 9+)

Replace `private readonly object _lock = new()` patterns.

```csharp
private readonly Lock _sync = new();

lock (_sync) { /* familiar syntax still works */ }

using (_sync.EnterScope())   // new scope-based API — preferred
{
    // critical section
}
```

---

## Pattern Matching Improvements (C# 11–14)

```csharp
if (items is [var first, ..])
    return first;

if (items is [])
    return Result.Failure(Error.Validation("ITEMS_EMPTY", "At least one item is required"));

return (command.Type, command.Status) switch
{
    (CommandType.Create, _) => HandleCreate(command, ct),
    (CommandType.Update, Status.Active) => HandleUpdate(command, ct),
    _ => Task.FromResult(Result.Failure(Error.Business("UNSUPPORTED", "Operation not supported")))
};
```

---

## Partial Properties (C# 13+)

Useful when source generators need to hook into property declarations (e.g., EF Core interceptors, Roslyn generators).

```csharp
public partial class Product
{
    public partial string Name { get; set; }  // declaration — generator supplies the body
}
```

---

## `allows ref struct` Constraint (C# 13+)

Enables generic methods to accept `ref struct` types like `Span<T>`.

```csharp
public static T ReadFirst<T>(ReadOnlySpan<T> span) where T : allows ref struct
    => span.IsEmpty ? default : span[0];
```

Rarely needed in application code — more relevant in infrastructure / serialization helpers.
