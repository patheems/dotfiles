# Validation in .NET 10 APIs

Contents:
- Two-Layer Architecture
- Request Layer — `AddValidation()` + Data Annotations
- Custom Format Validators
- Domain Layer — `CommandValidator<T>`
- Separation Example

## Two-Layer Architecture

| Layer | Mechanism | Responsibility |
|---|---|---|
| Request (Api) | `AddValidation()` + data annotations, or FluentValidation | Format: required fields, lengths, GUID format, regex |
| Domain (Application) | `CommandValidator<T>` (see `dispatcher-and-result.md`) | Business rules: cross-field logic, state machine guards, uniqueness |

These are complementary. Don't repeat format checks in `CommandValidator` if they're already on the request DTO.

---

## Request Layer — `AddValidation()` + Data Annotations

Register in `Program.cs`:
```csharp
builder.Services.AddValidation();  // .NET 10 — validates request bodies automatically
```

Annotate request DTOs in the `Api` layer:
```csharp
public sealed record CreateProductRequest
{
    [Required, StringLength(200, MinimumLength = 1)]
    public required string Name { get; init; }

    [StringLength(500)]
    public string? Description { get; init; }
}
```

When validation fails, ASP.NET Core returns `ValidationProblemDetails` (400) automatically — the endpoint handler is not invoked.

### When to reach for FluentValidation instead

Data annotations cover single-field format rules well but get awkward for
cross-property or conditional format rules (e.g. "EndDate is required only when
IsRecurring is true"). If the project already needs that, add FluentValidation and
wire it through `AddValidation()`'s pipeline rather than mixing both approaches for
the same DTO — pick one per project and stay consistent.

---

## Custom Format Validators

A `[ValidGuid]`-style attribute (or FluentValidation rule) that validates a `string`
property represents a GUID identifier catches malformed input as a 400
`ValidationProblemDetails` instead of an opaque `BadHttpRequestException` during JSON
deserialization:

```csharp
public sealed class ValidGuidAttribute : ValidationAttribute
{
    public override bool IsValid(object? value) =>
        value is not string s || Guid.TryParse(s, out _);
}
```

```csharp
[Required, ValidGuid]
public required string ParentId { get; init; }
```

Apply the same idea to any format the framework doesn't validate out of the box
(currency codes, phone numbers, slugs).

---

## Domain Layer — `CommandValidator<T>`

Use only for rules that need domain knowledge or cross-field logic.

```csharp
public sealed class CreateProductCommandValidator : CommandValidator<CreateProductCommand>
{
    protected override Result Validate(CreateProductCommand command) =>
        CombineResults(
            ValidateLength(command.Name, "Name", 1, 200, "PRODUCT_NAME_TOO_LONG"),
            command.StartDate >= command.EndDate
                ? Result.Failure(Error.Validation("PRODUCT_DATE_RANGE", "Start date must be before end date"))
                : Result.Success()
        );
}
```

For rules requiring a DB round-trip (uniqueness, existence checks), override
`ValidateAsync` instead of `Validate`:

```csharp
public sealed class CreateProductCommandValidator(IApplicationDbContext context)
    : CommandValidator<CreateProductCommand>
{
    public override async Task<Result> ValidateAsync(CreateProductCommand command, CancellationToken ct)
    {
        var nameTaken = await context.Products.AnyAsync(p => p.Name == command.Name, ct);
        return nameTaken
            ? Result.Failure(Error.Conflict("PRODUCT_NAME_TAKEN", "A product with this name already exists"))
            : Result.Success();
    }
}
```

**Helper methods on `CommandValidator<T>`:**

| Method | Purpose |
|---|---|
| `ValidateRequired(value, field, code)` | Null/whitespace check |
| `ValidateLength(value, field, min, max, code)` | String length bounds |
| `CombineResults(params ReadOnlySpan<Result>)` | Collect and return the first failure |

---

## Separation Example

A `CreateProduct` flow:

1. **Request DTO** (`[Required]`, `[StringLength]`, `[ValidGuid]`) → catches format errors before the handler runs
2. **Command** — constructed in the endpoint handler from the validated DTO
3. **`CommandValidator<CreateProductCommand>`** → catches business rules (date range, uniqueness)
4. **Entity `Create()` factory** → last line of defence for invariants that only the domain can enforce

This keeps format validation cheap and early, domain validation meaningful and contextual, and the domain invariant unbypassable even if a handler forgets to call the validator.
