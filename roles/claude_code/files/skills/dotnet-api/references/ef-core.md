# EF Core Patterns for .NET 10

Contents:
- Always `AsNoTracking()` in Query Handlers
- Server-Side Projections (Always)
- `AsSplitQuery()` for Multiple Collection Navigations
- Compiled Queries
- Pagination Pattern
- `DbUpdateException` Handling
- Cross-Cutting Concerns via `SaveChangesInterceptor`

## Always `AsNoTracking()` in Query Handlers

Query handlers are read-only — change tracking is pure overhead.

```csharp
var items = await context.Products
    .AsNoTracking()
    .Select(ProductDtoProjection.ToDto)
    .ToListAsync(ct);
```

For queries with shared-PK navigation joins, use `.AsNoTrackingWithIdentityResolution()` to deduplicate without change tracking.

## Server-Side Projections (Always)

Never load a full entity for a read. Project down to the DTO directly in SQL.

```csharp
// Wrong — loads full entity graph, allocates unused columns
var product = await context.Products.FindAsync(id);
return new ProductDto(product.Id.Value, product.Name);

// Right — single round-trip, only needed columns
var dto = await context.Products
    .AsNoTracking()
    .Where(p => p.Id == id)
    .Select(ProductDtoProjection.ToDto)
    .FirstOrDefaultAsync(ct);
```

Keep the projection expression in a static class so it's reused and EF Core only translates it once.

```csharp
public static class ProductDtoProjection
{
    public static readonly Expression<Func<Product, ProductDto>> ToDto =
        p => new ProductDto(p.Id.Value, p.Name, p.CreatedAt);
}
```

## `AsSplitQuery()` for Multiple Collection Navigations

Use when you can't avoid multiple `Include()` calls on collection properties. Without it, EF Core generates a JOIN that multiplies rows (cartesian explosion).

```csharp
var products = await context.Products
    .AsNoTracking()
    .Include(p => p.Variants)
    .Include(p => p.Tags)
    .AsSplitQuery()    // two batched SQL queries instead of one cartesian JOIN
    .ToListAsync(ct);
```

> Prefer eliminating the `Include()` entirely via projection if you only need specific fields from the navigation. `AsSplitQuery` is the right fix when you genuinely need the full navigation graph.

## Compiled Queries

For hot-path queries called at high frequency, compiled queries avoid repeated expression-tree compilation.

```csharp
private static readonly Func<ApplicationDbContext, ProductId, Task<ProductDto?>> GetProductById =
    EF.CompileAsyncQuery((ApplicationDbContext ctx, ProductId id) =>
        ctx.Products
            .AsNoTracking()
            .Where(p => p.Id == id)
            .Select(p => new ProductDto(p.Id.Value, p.Name, p.CreatedAt))
            .FirstOrDefault());

// Usage (expression compiled once, reused every call)
var dto = await GetProductById(context, productId);
```

Use for list endpoints that run under heavy load. Don't bother for admin/low-frequency endpoints.

## Pagination Pattern

```csharp
public async Task<Result<PagedResult<ProductDto>>> HandleAsync(ListProductsQuery query, CancellationToken ct)
{
    var baseQuery = context.Products.AsNoTracking();

    var total = await baseQuery.CountAsync(ct);
    var items = await baseQuery
        .OrderBy(p => p.Name)
        .Skip((query.Page - 1) * query.PageSize)
        .Take(query.PageSize)
        .Select(ProductDtoProjection.ToDto)
        .ToListAsync(ct);

    return Result<PagedResult<ProductDto>>.Success(new PagedResult<ProductDto>(items, total, query.Page, query.PageSize));
}
```

## `DbUpdateException` Handling

Wrap `SaveChangesAsync` in command handlers when there's a unique constraint that could race.

```csharp
try { await context.SaveChangesAsync(ct); }
catch (DbUpdateException)
{
    return Result<Guid>.Failure(Error.Conflict("PRODUCT_DUPLICATE", "A product with this name already exists"));
}
```

## Cross-Cutting Concerns via `SaveChangesInterceptor`

Anything that must happen on every insert/update — audit timestamps, soft-delete
enforcement, and (if the app is multi-tenant) tenant stamping — belongs in a
`SaveChangesInterceptor`, not scattered across handlers or entity factories.

```csharp
public sealed class AuditInterceptor(TimeProvider time) : SaveChangesInterceptor
{
    public override InterceptionResult<int> SavingChanges(DbContextEventData eventData, InterceptionResult<int> result)
    {
        var now = time.GetUtcNow().UtcDateTime;
        foreach (var entry in eventData.Context!.ChangeTracker.Entries<IAuditable>())
        {
            if (entry.State == EntityState.Added) entry.Entity.CreatedAt = now;
            if (entry.State is EntityState.Added or EntityState.Modified) entry.Entity.ModifiedAt = now;
        }
        return base.SavingChanges(eventData, result);
    }
}
```

```csharp
// Infrastructure/DependencyInjection.cs
services.AddDbContext<ApplicationDbContext>(options =>
    options.AddInterceptors(new AuditInterceptor(timeProvider)));
```

**Implication for entity factories:** `Create()` never sets `CreatedAt`/`ModifiedAt` — the interceptor does, on `SaveChangesAsync`.

### Multi-tenancy (if applicable)

The same interceptor pattern, plus a global query filter, is how tenant isolation is
usually done — scope every query to the current tenant automatically instead of
hand-writing `.Where(x => x.TenantId == tenantId)` in every handler:

```csharp
// OnModelCreating
modelBuilder.Entity<Product>().HasQueryFilter(p => p.TenantId == _currentTenant.TenantId);
```

A `TenantInterceptor` mirrors `AuditInterceptor`: on `Added` entities, set `TenantId`
from the current-tenant resolver; on `Modified`, leave it untouched (don't let an
update move an entity between tenants).

**When to use `.IgnoreQueryFilters()`:** admin/audit endpoints that need to see
soft-deleted records or cross-tenant data. Treat every call site as something to
justify in review — it's an intentional bypass of an isolation guarantee.

```csharp
var all = await context.Products
    .AsNoTracking()
    .IgnoreQueryFilters()
    .Select(ProductDtoProjection.ToDto)
    .ToListAsync(ct);
```
