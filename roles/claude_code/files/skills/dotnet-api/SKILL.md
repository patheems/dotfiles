---
name: dotnet-api
description: >
  Implement .NET Core Web API backend features using .NET 10 / C# 14 as the baseline
  standard. Covers CQRS with a lightweight in-process dispatcher, the Result pattern
  (no exceptions for expected failures), Clean Architecture layering (Domain /
  Application / Infrastructure / Api), Minimal APIs with built-in OpenAPI, C# 14 idioms
  (field keyword, extension members, primary constructors, collection expressions),
  EF Core query patterns, performance patterns (Span/Memory, frozen collections,
  compiled queries), and modern async/concurrency (Task.WhenEach, IAsyncEnumerable,
  TimeProvider, Channel).

  Use this skill whenever the user asks to: add a feature, create a command/query/
  handler/validator/domain entity/endpoint, write or refactor .NET backend code, ask
  about C# 14 language features, EF Core query patterns, performance patterns, async
  patterns, or OpenAPI setup — even if they just say "add an endpoint for X", "create
  the backend for Y", or "how should I write Z in modern C#". For architecture-level
  decisions about splitting a system into services, cross-service messaging, or
  distributed consistency, use the dotnet-microservices skill instead. When in doubt,
  trigger.
---

# .NET Core API Development — .NET 10 / C# 14

## Project Architecture

Clean Architecture, dependencies point inward. Adjust namespaces to the project; the
shape stays the same regardless of app name.

```
src/
├── {App}.Domain/           # Entities, value objects, primitives — zero dependencies
│   ├── Entities/
│   ├── Primitives/         # Strongly-typed IDs (e.g. ProductId, OrderId)
│   └── Common/             # Shared interfaces (IAuditable, ISoftDeletable, etc.)
├── {App}.Application/      # CQRS handlers, validators, DTOs — depends on Domain only
│   ├── Features/
│   │   └── {Resource}/
│   │       ├── Commands/{Action}{Resource}/
│   │       ├── Queries/{Action}{Resource}/
│   │       └── Common/     # DTOs, projections
│   ├── Abstractions/       # IApplicationDbContext, dispatcher interfaces, etc.
│   └── DependencyInjection.cs
├── {App}.Infrastructure/   # EF Core / external services — depends on Application
│   ├── Persistence/
│   ├── Services/
│   └── DependencyInjection.cs
└── {App}.Api/               # Minimal API endpoints, auth, middleware
    ├── Endpoints/{Resources}/
    ├── Extensions/
    └── Program.cs
```

For a system split across multiple deployable services rather than one API, see the
**Modular Monolith** guidance in `dotnet-microservices` — it's the recommended
starting point even when the long-term goal is microservices.

## Core Patterns

- **CQRS dispatcher** — commands/queries routed to handlers → read `references/dispatcher-and-result.md`
- **Result pattern** — `Result` / `Result<T>` / `Error` types instead of exceptions for expected failures → same file

Read that file before writing handler or validator code — every example below depends on it.

---

## C# 14 Baseline Standards

Full language reference → `references/csharp-idioms.md`.

**Primary constructors** — always, on every handler/validator/service:
```csharp
public sealed class CreateProductCommandHandler(IApplicationDbContext context)
    : ICommandHandler<CreateProductCommand, Result<Guid>> { ... }
```

**Collection expressions** — always, instead of `new List<>()`, `new T[]{}`, etc.:
```csharp
List<string> names = [];
var merged = [..existing, newItem];
```

**`field` keyword** — for property normalization in entities (not validation — that stays in `Create()`):
```csharp
public string Name { get; private set => field = value.Trim(); }
```

**`System.Threading.Lock`** — replace `lock (object _lock)` with `Lock _sync = new()`.

**`sealed`** on all handlers, validators, and services — enables JIT devirtualization.

**C# 14 `extension` types** — `ToHttpResult()`, `ToCreatedResult()`, `ToNoContentResult()` are extension members on `Result<T>`, not static extension methods. See → `references/csharp-idioms.md`

---

## Comment discipline

Readable code needs few comments. Names, types, and small methods carry the meaning — a comment is the exception, not the default.

- **Comment the *why*, never the *what*.** Never narrate what a line does or restate the code. Add a short comment only for the non-obvious: a constraint, a gotcha, or a deliberate deviation.
- **Prefer a better name or a smaller method over a comment.** If a block needs a comment to be understood, extracting it into a well-named method usually removes the need.
- **XML doc (`///`) only on genuine public-API contracts** worth documenting — a shared library surface or a non-obvious behavioural promise. Don't `///` every handler, command, or DTO; it just restates the signature.

---

## Key Patterns

### Strongly-Typed IDs (Domain/Primitives)

Never use raw `Guid` inside the domain.

```csharp
public readonly record struct ProductId(Guid Value)
{
    public static ProductId New() => new(Guid.NewGuid());
    public static ProductId Empty => new(Guid.Empty);
}
```

### Domain Entity

`CreatedAt` / `ModifiedAt` set automatically by a `SaveChangesInterceptor` — never set them in handlers. See `references/ef-core.md` for the interceptor.

```csharp
public sealed class Product : Entity<ProductId>, IAuditable
{
    private Product(ProductId id, string name) : base(id)
    {
        Name = name;
    }

    // C# 14: use `field` for light normalization only
    public string Name { get; private set => field = value.Trim(); }

    public DateTime CreatedAt { get; set; }  // set by AuditInterceptor
    public DateTime ModifiedAt { get; set; } // set by AuditInterceptor

    public ICollection<ProductVariant> Variants { get; private set; } = [];

    public static Result<Product> Create(string name)
    {
        if (string.IsNullOrWhiteSpace(name))
            return Result<Product>.Failure(Error.Validation("PRODUCT_NAME_REQUIRED", "Name is required"));

        return Result<Product>.Success(new Product(ProductId.New(), name));
    }

    public Result Rename(string name)
    {
        if (string.IsNullOrWhiteSpace(name))
            return Result.Failure(Error.Validation("PRODUCT_NAME_REQUIRED", "Name is required"));
        Name = name;
        return Result.Success();
    }
}
```

### Command

Records implement `ICommand`. Use primitive types — not domain types — in the command; convert at the handler boundary.

```csharp
public sealed record CreateProductCommand(string Name) : ICommand;
```

### Command Handler

```csharp
public sealed class CreateProductCommandHandler(IApplicationDbContext context)
    : ICommandHandler<CreateProductCommand, Result<Guid>>
{
    public async Task<Result<Guid>> HandleAsync(CreateProductCommand command, CancellationToken ct)
    {
        var result = Product.Create(command.Name);
        if (result.IsFailure) return Result<Guid>.Failure(result.Error);

        context.Products.Add(result.Value);
        try { await context.SaveChangesAsync(ct); }
        catch (DbUpdateException)
        {
            return Result<Guid>.Failure(Error.Conflict("PRODUCT_DUPLICATE", "A product with this name already exists"));
        }

        return Result<Guid>.Success(result.Value.Id.Value);
    }
}
```

### Validation — Two Layers

**Request layer** — use `AddValidation()` (.NET 10) + data annotations on request DTOs, or FluentValidation if the project already depends on it. This runs before the command is constructed and returns `ValidationProblemDetails` automatically.

```csharp
// Request DTO (in Api layer)
public sealed record CreateProductRequest
{
    [Required, StringLength(200, MinimumLength = 1)]
    public required string Name { get; init; }
}

// Program.cs
builder.Services.AddValidation();
```

**Domain layer** — use `CommandValidator<T>` only for business rules that require domain context (cross-field rules, existence checks, state machine guards). Do not duplicate format validation here.

```csharp
public sealed class CreateProductCommandValidator : CommandValidator<CreateProductCommand>
{
    protected override Result Validate(CreateProductCommand command) =>
        ValidateLength(command.Name, "Name", 1, 200, "PRODUCT_NAME_TOO_LONG");
}
```

Full two-layer rationale and helper methods → `references/validation.md`.

### Query + Handler

```csharp
public sealed record GetProductQuery(Guid ProductId) : IQuery<Result<ProductDto>>;

public sealed class GetProductQueryHandler(IApplicationDbContext context)
    : IQueryHandler<GetProductQuery, Result<ProductDto>>
{
    public async Task<Result<ProductDto>> HandleAsync(GetProductQuery query, CancellationToken ct)
    {
        var productId = new ProductId(query.ProductId);
        var product = await context.Products
            .AsNoTracking()
            .Where(p => p.Id == productId)
            .Select(ProductDtoProjection.ToDto)
            .FirstOrDefaultAsync(ct);

        return product is null
            ? Result<ProductDto>.Failure(Error.NotFound("PRODUCT_NOT_FOUND", $"Product '{query.ProductId}' was not found"))
            : Result<ProductDto>.Success(product);
    }
}
```

### DTO + Projection

```csharp
public sealed record ProductDto(Guid Id, string Name, DateTime CreatedAt);

public static class ProductDtoProjection
{
    public static readonly Expression<Func<Product, ProductDto>> ToDto =
        p => new ProductDto(p.Id.Value, p.Name, p.CreatedAt);
}
```

### Minimal API Endpoint

```csharp
public static class ProductsEndpoints
{
    public static IEndpointRouteBuilder MapProductsEndpoints(this IEndpointRouteBuilder app)
    {
        var group = app.MapGroup("/api/products")
            .WithTags("Products");

        group.MapGet("/", ListProducts)
            .WithName("ListProducts")
            .WithSummary("Lists all products")
            .Produces<PagedResult<ProductDto>>()
            .ProducesProblem(StatusCodes.Status400BadRequest);

        group.MapPost("/", CreateProduct)
            .WithName("CreateProduct")
            .WithSummary("Creates a new product")
            .Produces<Guid>(StatusCodes.Status201Created)
            .ProducesValidationProblem()
            .ProducesProblem(StatusCodes.Status409Conflict);

        return app;
    }

    private static async Task<IResult> ListProducts(
        ICommandQueryDispatcher dispatcher,
        CancellationToken ct,
        [FromQuery] int page = 1,
        [FromQuery] int pageSize = 100)
    {
        var result = await dispatcher.QueryAsync<ListProductsQuery, Result<PagedResult<ProductDto>>>(
            new ListProductsQuery(page, pageSize), ct);
        return result.ToHttpResult();
    }

    private static async Task<IResult> CreateProduct(
        [AsParameters] CreateProductRequest request,
        ICommandQueryDispatcher dispatcher,
        CancellationToken ct)
    {
        var command = new CreateProductCommand(request.Name);
        var result = await dispatcher.DispatchAsync<CreateProductCommand, Result<Guid>>(command, ct);
        return result.ToCreatedResult(id => $"/api/products/{id}");
    }
}
```

**Endpoint rules:**
- Request validation is handled by `AddValidation()` — no manual model-state checks
- `[AsParameters]` on request DTOs separates the validated input from the command record
- `.ToHttpResult()` → 200, `.ToCreatedResult(uriFactory)` → 201, `.ToNoContentResult()` → 204
- These are C# 14 `extension` members on `Result<T>` — see `references/csharp-idioms.md`

---

## .NET 10 OpenAPI + Minimal API cross-cutting concerns

Setup, document transformers, versioning → `references/minimal-apis-and-openapi.md`. Highlights:

- Use the built-in `Microsoft.AspNetCore.OpenApi` package (`AddOpenApi` / `MapOpenApi` + Scalar UI). Don't reach for Swashbuckle on a new .NET 10 project.
- `builder.Services.AddProblemDetails()` — every unhandled exception and validation failure returns RFC 9457 `ProblemDetails`, not an ad-hoc error shape.
- `builder.Services.AddRateLimiter(...)` — built-in fixed/sliding-window/token-bucket limiters, no external package.
- `builder.Services.AddHealthChecks().AddDbContextCheck<ApplicationDbContext>()` — map to `/health`; a dedicated `/health/ready` (dependencies) vs `/health/live` (process up) split matters once the app runs behind an orchestrator.

---

## Error Codes

Define as `const string` in a static `ErrorCodes` class per feature. Format: `{ENTITY}_{DESCRIPTION}` in SCREAMING_SNAKE_CASE.

| Situation | Factory |
|---|---|
| Missing / empty field | `Error.Validation(code, msg)` |
| Business rule violation | `Error.Business(code, msg)` |
| Entity not found | `Error.NotFound(code, msg)` |
| Duplicate / conflict | `Error.Conflict(code, msg)` |

The error *code* stays `SCREAMING_SNAKE_CASE` and is a stable identifier clients can branch on; the *message* is a plain, human sentence — don't overload the message with information a client should be parsing the code for instead.

---

## EF Core — What Runs Automatically vs. What You Write

`ApplicationDbContext` applies audit timestamps via a `SaveChangesInterceptor` — do not replicate that in handlers. If the project is multi-tenant, the same mechanism (an interceptor + a global query filter) is the right place for tenant isolation — see `references/ef-core.md` for both patterns, including when to reach for `.IgnoreQueryFilters()`.

## DI Registration

```csharp
// Program.cs
builder.Services.AddValidation();  // .NET 10 — validates request DTOs via data annotations
builder.Services.AddProblemDetails();
builder.Services.AddOpenApi();

// Application/DependencyInjection.cs
services.AddCommandQueryHandlers(typeof(IApplicationAssemblyMarker).Assembly);

// Infrastructure/DependencyInjection.cs
services.AddDbContext<ApplicationDbContext>(options =>
    options.AddInterceptors(new AuditInterceptor(timeProvider)));
services.AddScoped<IApplicationDbContext>(p => p.GetRequiredService<ApplicationDbContext>());
```

## Feature Checklist

For a new feature, copy this into your response and tick items off as you go:

```
- [ ] Domain: entity / strongly-typed ID / errors
- [ ] Application: command or query + handler (+ CommandValidator for business rules)
- [ ] Api: request DTO with annotations, endpoint mapped and returning Result-mapped responses
- [ ] Infrastructure: EF configuration and migration if the schema changed
- [ ] DI registration covers any new services
- [ ] `dotnet build` passes with no new warnings
- [ ] `dotnet test` passes
```

If the build or a test fails, go back to the step that caused it and fix it there. Don't tick the last two boxes until both commands have passed.

---

## Deep Dives

Read the relevant reference when needed — don't load all of them upfront:

- `references/dispatcher-and-result.md` — the CQRS dispatcher and Result/Error types, hand-rolled from scratch, plus when a library (Mediator, FluentResults) is worth it instead
- `references/validation.md` — AddValidation setup, the two-layer validation pattern, CommandValidator helpers
- `references/ef-core.md` — AsNoTracking, projections, compiled queries, AsSplitQuery, interceptors, global filters, pagination
- `references/minimal-apis-and-openapi.md` — OpenAPI transformers, ProblemDetails, rate limiting, health checks, API versioning
- `references/csharp-idioms.md` — full C# 14 / extension types reference
- `references/performance.md` — Span/Memory, frozen collections, SearchValues, object pooling, benchmarking
- `references/async.md` — Task.WhenEach, IAsyncEnumerable, Channel<T>, TimeProvider, cancellation patterns

---

## When the system outgrows a single API

Everything above assumes one deployable API talking to one database. When you're
designing module boundaries inside that API, introducing background/event-driven
processing, splitting into multiple services, or handling distributed consistency —
switch to the **`dotnet-microservices`** skill. Start there even if the immediate
task is "just" organizing features into modules; the module boundaries you draw now
are the seam you'd extract along later.
