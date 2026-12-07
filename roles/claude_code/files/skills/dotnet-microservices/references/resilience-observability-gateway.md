# Resilience, Observability, and the API Gateway

Contents:
- Resilience for cross-service calls
- API Gateway (YARP)
- Observability across services
- Health checks per service

## Resilience for cross-service calls

Every network call between services can fail in ways an in-process method call never
could: transient network blips, an overloaded downstream returning 503s, a downstream
hanging indefinitely. .NET 8+ ships production-ready resilience primitives — no need
to hand-roll retry loops.

```csharp
builder.Services.AddHttpClient<IPaymentsClient, PaymentsClient>(client =>
{
    client.BaseAddress = new Uri(builder.Configuration["Services:Payments"]!);
})
.AddStandardResilienceHandler(options =>
{
    options.Retry.MaxRetryAttempts = 3;
    options.Retry.BackoffType = DelayBackoffType.Exponential;
    options.CircuitBreaker.FailureRatio = 0.5;
    options.CircuitBreaker.SamplingDuration = TimeSpan.FromSeconds(30);
    options.AttemptTimeout.Timeout = TimeSpan.FromSeconds(5);
    options.TotalRequestTimeout.Timeout = TimeSpan.FromSeconds(20);
});
```

`AddStandardResilienceHandler` (from `Microsoft.Extensions.Http.Resilience`, built on
Polly v8) bundles retry, circuit breaker, and timeout into one pipeline with sane
defaults — reach for hand-tuned Polly pipelines only when the standard handler's
defaults genuinely don't fit a specific call's risk profile.

Install in the calling service: `dotnet add package Microsoft.Extensions.Http.Resilience`.

**Rules of thumb:**
- Only retry idempotent operations, or operations made idempotent via an idempotency
  key (see the inbox pattern in `messaging-and-consistency.md`) — retrying a
  non-idempotent "charge card" call on a timeout can double-charge if the first
  attempt actually succeeded and only the response was lost.
- A circuit breaker that's open should fail fast, not queue requests — the point is
  to stop hammering a downstream that's already struggling, and to give the caller a
  fast, actionable failure instead of a slow timeout.
- Set the *total* request timeout shorter than whatever timeout the caller of this
  service is working with, so a slow downstream doesn't cascade into the caller's own
  timeout budget being exhausted with nothing to show for it.

## API Gateway (YARP)

Once there's more than one service, clients need a single entry point rather than
knowing the address of every service individually. [YARP](https://microsoft.github.io/reverse-proxy/)
(Yet Another Reverse Proxy) is the .NET-native choice — it's what Microsoft itself
runs Azure App Service on, and it integrates directly with ASP.NET Core's
authentication, rate limiting, and resilience middleware rather than requiring a
separate gateway product with its own config language.

Install in the gateway project: `dotnet add package Yarp.ReverseProxy`.

```csharp
// Gateway's Program.cs
builder.Services.AddReverseProxy()
    .LoadFromConfig(builder.Configuration.GetSection("ReverseProxy"));

app.MapReverseProxy();
```

```json
{
  "ReverseProxy": {
    "Routes": {
      "catalog": { "ClusterId": "catalog", "Match": { "Path": "/api/catalog/{**catch-all}" } },
      "ordering": { "ClusterId": "ordering", "Match": { "Path": "/api/orders/{**catch-all}" } }
    },
    "Clusters": {
      "catalog": { "Destinations": { "d1": { "Address": "http://catalog-service/" } } },
      "ordering": { "Destinations": { "d1": { "Address": "http://ordering-service/" } } }
    }
  }
}
```

Put cross-cutting concerns that apply to every service at the gateway rather than
duplicating them in each: authentication/token validation, rate limiting, request
logging, and response caching for cacheable reads. Don't put business logic in the
gateway — it routes and enforces cross-cutting policy, it doesn't know about orders
or products.

Don't reach for a gateway prematurely on a two-service system where clients can just
call both directly — but as soon as service count and the need for a uniform
auth/rate-limiting policy grow, the gateway earns its keep quickly, and retrofitting
one after clients have hardcoded individual service URLs is more painful than adding
it early.

## Observability across services

A single request that spans a gateway, three services, and a background outbox
processor is impossible to debug from logs alone unless every hop shares a trace
context. Use OpenTelemetry from the start, not as a later addition. Install the packages the
snippet below uses:

```bash
dotnet add package OpenTelemetry.Extensions.Hosting
dotnet add package OpenTelemetry.Exporter.OpenTelemetryProtocol
dotnet add package OpenTelemetry.Instrumentation.AspNetCore
dotnet add package OpenTelemetry.Instrumentation.Http
dotnet add package OpenTelemetry.Instrumentation.Runtime
dotnet add package OpenTelemetry.Instrumentation.EntityFrameworkCore --prerelease
```

```csharp
builder.Services.AddOpenTelemetry()
    .ConfigureResource(r => r.AddService(serviceName: "ordering-service"))
    .WithTracing(tracing => tracing
        .AddAspNetCoreInstrumentation()
        .AddHttpClientInstrumentation()
        .AddEntityFrameworkCoreInstrumentation()
        .AddOtlpExporter())
    .WithMetrics(metrics => metrics
        .AddAspNetCoreInstrumentation()
        .AddRuntimeInstrumentation()
        .AddOtlpExporter());
```

- **Traces**: propagate the trace context through HTTP headers automatically
  (`AddHttpClientInstrumentation` handles this) and through message headers manually
  when publishing to a broker — a trace that stops at the outbox boundary loses the
  ability to follow a request from "order placed" through to "payment captured"
  across an asynchronous hop, which is often the exact hop you need to debug.
- **Metrics**: request rate, error rate, and duration per service at minimum (the
  "RED" metrics) — enough to know *which* service is unhealthy before you go looking
  at logs.
- **Logs**: structured, and tagged with the trace ID so a log line can be pivoted
  back into the trace that produced it. Centralize them (Seq, ELK, or your cloud
  provider's log aggregation) — per-service log files that require SSHing into a box
  don't scale past the first incident.

## Health checks per service

Each service exposes its own liveness/readiness endpoints (see `dotnet-api` →
`references/minimal-apis-and-openapi.md`); the gateway or orchestrator uses readiness
to decide whether to route traffic to an instance. A service's readiness check should
verify its *own* critical dependencies (its database, the broker connection) — not
transitively probe every other service it might call, which just makes one service's
health check flap because a completely different service is having a bad day.
