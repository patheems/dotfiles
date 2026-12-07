# Minimal APIs, OpenAPI, and Cross-Cutting HTTP Concerns — .NET 10

Contents:
- OpenAPI Setup (Program.cs)
- `ProblemDetails` Everywhere
- Rate Limiting
- Health Checks

## OpenAPI Setup (Program.cs)

```csharp
// services
builder.Services.AddOpenApi(options =>
{
    options.AddDocumentTransformer<BearerSecuritySchemeTransformer>();
});

// middleware (dev only — never expose /openapi in production)
if (app.Environment.IsDevelopment())
{
    app.MapOpenApi();              // JSON spec at /openapi/v1.json
    app.MapScalarApiReference();   // Scalar UI at /scalar/v1
}
```

No NuGet packages beyond `Microsoft.AspNetCore.OpenApi` (ships with the .NET 10 SDK) and `Scalar.AspNetCore` for the UI (`dotnet add package Scalar.AspNetCore`). Don't add Swashbuckle to a new .NET 10 project.

### Document Transformers

Transformers run at spec-generation time. Use them to inject security schemes, server URLs, or document-level metadata.

```csharp
internal sealed class BearerSecuritySchemeTransformer(IAuthenticationSchemeProvider schemeProvider)
    : IOpenApiDocumentTransformer
{
    public async Task TransformAsync(OpenApiDocument document, OpenApiDocumentTransformerContext context, CancellationToken ct)
    {
        var schemes = await schemeProvider.GetAllSchemesAsync();
        if (!schemes.Any(s => s.Name == JwtBearerDefaults.AuthenticationScheme))
            return;

        document.Components ??= new OpenApiComponents();
        document.Components.SecuritySchemes ??= new Dictionary<string, OpenApiSecurityScheme>();
        document.Components.SecuritySchemes["Bearer"] = new OpenApiSecurityScheme
        {
            Type = SecuritySchemeType.Http,
            Scheme = "bearer",
            BearerFormat = "JWT"
        };
    }
}
```

### Operation-Level Metadata

`WithSummary`, `WithDescription`, and `Produces`/`ProducesProblem` cover most cases. Use `.WithOpenApi()` only when you need to modify the generated `OpenApiOperation` directly.

```csharp
group.MapPost("/", CreateProduct)
    .WithName("CreateProduct")
    .WithSummary("Creates a new product")
    .Produces<Guid>(StatusCodes.Status201Created)
    .ProducesValidationProblem()
    .ProducesProblem(StatusCodes.Status409Conflict)
    .WithOpenApi(op =>
    {
        op.Description = "Not idempotent — a 409 means the resource already exists.";
        return op;
    });
```

### Versioning

When the API needs multiple versions, register a separate document per version:

```csharp
builder.Services.AddOpenApi("v1");
builder.Services.AddOpenApi("v2");
app.MapOpenApi("/openapi/{documentName}.json");

var v1 = app.NewVersionedApi("v1");
var v2 = app.NewVersionedApi("v2");
```

### Common Problems

**Schema shows `{}` for a type instead of its properties.** Ensure the type and its properties are public; record types need `init` accessors.

**Bearer token not shown in Scalar UI.** Register the security-scheme transformer and ensure `SecuritySchemes` are added to `Components`.

**`MapOpenApi()` returns 404 in production.** Correct — it should only be called inside `if (app.Environment.IsDevelopment())`.

---

## `ProblemDetails` Everywhere

```csharp
builder.Services.AddProblemDetails(options =>
{
    options.CustomizeProblemDetails = ctx =>
    {
        ctx.ProblemDetails.Extensions["traceId"] = ctx.HttpContext.TraceIdentifier;
    };
});

// after UseExceptionHandler / before endpoints
app.UseExceptionHandler();
app.UseStatusCodePages();
```

Every unhandled exception and validation failure returns RFC 9457 `ProblemDetails`.
Handlers still map expected failures to specific status codes via `Result` →
`ToHttpResult()` (see `dispatcher-and-result.md`) — `AddProblemDetails` is the
catch-all for the unexpected, not a substitute for the `Result` pattern.

## Rate Limiting

Built into ASP.NET Core — no external package needed.

```csharp
builder.Services.AddRateLimiter(options =>
{
    options.AddFixedWindowLimiter("api", limiterOptions =>
    {
        limiterOptions.PermitLimit = 100;
        limiterOptions.Window = TimeSpan.FromMinutes(1);
        limiterOptions.QueueLimit = 0;
    });
    options.RejectionStatusCode = StatusCodes.Status429TooManyRequests;
});

app.UseRateLimiter();

group.RequireRateLimiting("api");
```

Use a sliding-window or token-bucket limiter instead of fixed-window when traffic is bursty and a hard per-minute cliff would reject legitimate spikes.

## Health Checks

```csharp
builder.Services.AddHealthChecks()
    .AddDbContextCheck<ApplicationDbContext>("database")
    .AddCheck<ExternalServiceHealthCheck>("payments-api");

app.MapHealthChecks("/health/live", new HealthCheckOptions { Predicate = _ => false }); // process is up
app.MapHealthChecks("/health/ready", new HealthCheckOptions { Predicate = _ => true });  // dependencies are reachable
```

The liveness/readiness split matters once the app runs behind an orchestrator
(Kubernetes, ECS): liveness failing triggers a restart, readiness failing just pulls
the instance out of rotation — don't wire a flaky downstream dependency into the
liveness check or a transient blip restarts a perfectly healthy process.
