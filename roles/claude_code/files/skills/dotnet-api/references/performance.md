# Performance Patterns for .NET 10

> EF Core query optimization (AsNoTracking, compiled queries, projections, AsSplitQuery) → `ef-core.md`

## Span\<T\> / Memory\<T\>

Use `ReadOnlySpan<T>` for processing buffers without heap allocations — parsing external identifiers, processing uploaded CSV data, building delimited strings.

```csharp
public static bool TryParseCode(ReadOnlySpan<char> input, out string prefix, out int number)
{
    int sep = input.IndexOf('|');
    if (sep < 0) { prefix = default!; number = 0; return false; }
    prefix = input[..sep].ToString();
    return int.TryParse(input[(sep + 1)..], out number);
}
```

`Memory<T>` is the heap-compatible sibling — use it when you need to store a slice across `await` points.

```csharp
async Task ProcessChunksAsync(Memory<byte> buffer, CancellationToken ct)
{
    await stream.ReadExactlyAsync(buffer, ct);
    Process(buffer.Span);
}
```

## Frozen Collections (.NET 8+)

`FrozenDictionary<K,V>` and `FrozenSet<T>` are read-only collections optimised for lookup. Build once at startup, use everywhere.

```csharp
var featureMap = featureCodes
    .Select(f => KeyValuePair.Create(f.Code, f))
    .ToFrozenDictionary(StringComparer.OrdinalIgnoreCase);

if (!featureMap.TryGetValue(command.FeatureCode, out var feature))
    return Result.Failure(Error.NotFound("FEATURE_NOT_FOUND", "Feature not found"));
```

## `SearchValues<T>` (.NET 8+)

Vectorized scanning for known character sets.

```csharp
private static readonly SearchValues<char> InvalidNameChars = SearchValues.Create("<>\"'&");

public static bool HasInvalidChars(ReadOnlySpan<char> name) => name.ContainsAny(InvalidNameChars);
```

## Object Pooling

For expensive objects reused on every request (e.g., `StringBuilder`, large buffers).

```csharp
services.AddSingleton(ObjectPool.Create<StringBuilder>());

public sealed class ProductExporter(ObjectPool<StringBuilder> pool)
{
    public string Export(IEnumerable<ProductDto> products)
    {
        var sb = pool.Get();
        try
        {
            foreach (var p in products) sb.AppendLine($"{p.Id},{p.Name}");
            return sb.ToString();
        }
        finally { pool.Return(sb); }
    }
}
```

## `sealed` for Devirtualization

Always mark handlers, validators, and services `sealed`. The JIT can devirtualize virtual dispatch on sealed types.

## Benchmarking with BenchmarkDotNet

When investigating a performance hypothesis, write a micro-benchmark rather than guessing.

```csharp
[MemoryDiagnoser]
public class ProductParserBenchmarks
{
    private readonly string _input = "ABC|123";

    [Benchmark(Baseline = true)]
    public void StringSplit() => _input.Split('|');

    [Benchmark]
    public void SpanParse() => TryParseCode(_input.AsSpan(), out _, out _);
}
```

Run with `dotnet run -c Release` in the benchmark project.
