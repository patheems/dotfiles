# CQRS Dispatcher + Result Pattern Reference

Contents:
- Why hand-roll instead of MediatR
- Result / Error Types
- HTTP Result Mapping (C# 14 extension members, Api layer)
- Dispatcher Interfaces
- Dispatcher Implementation
- Validator Base Class
- DI Registration (Scrutor assembly scanning, or hand-write it for a small codebase)
- Rules

These two pieces are the foundation everything else in this skill builds on. Both are
small enough to hand-roll (shown below, ~150 lines total) — reach for a library only
when the team already depends on one or has a concrete need the hand-rolled version
doesn't cover.

## Why hand-roll instead of MediatR

MediatR (v13+, mid-2025 onward) requires a commercial license for teams with
"programmatic access" developers above the free tier — factor that into the decision
before adding it to a new project. Reasonable options, in order of how much they cost
you later:

1. **Hand-rolled dispatcher** (below) — zero dependencies, full control, ~50 lines.
2. **[`Mediator`](https://github.com/martinothamar/Mediator) by Martin Othamar** — source-generator based (no reflection), MIT-licensed, near drop-in for MediatR syntax if the team wants a library. Handlers return `ValueTask` instead of `Task`.
3. **MediatR** — fine if the team is within its free tier and wants the ecosystem/ergonomics; don't add it reflexively.

The examples in this skill use the hand-rolled interfaces below; swap the
implementation, not the handler code, if the team picks a library later — that's the
point of depending on an abstraction (`ICommandQueryDispatcher`) rather than a
concrete package.

## Result / Error Types

```csharp
public readonly struct Result
{
    public bool IsSuccess { get; }
    public bool IsFailure => !IsSuccess;
    public Error Error { get; }

    private Result(bool isSuccess, Error error)
    {
        IsSuccess = isSuccess;
        Error = error;
    }

    public static Result Success() => new(true, Error.None);
    public static Result Failure(Error error) => new(false, error);
}

public readonly struct Result<T>
{
    public bool IsSuccess { get; }
    public bool IsFailure => !IsSuccess;
    public T Value { get; }
    public Error Error { get; }

    private Result(bool isSuccess, T value, Error error)
    {
        IsSuccess = isSuccess;
        Value = value;
        Error = error;
    }

    public static Result<T> Success(T value) => new(true, value, Error.None);
    public static Result<T> Failure(Error error) => new(false, default!, error);

    public static implicit operator Result<T>(T value) => Success(value);
}

public enum ErrorType { None, Validation, NotFound, Conflict, Business, Unauthorized, Internal, ExternalService }

public sealed record Error(string Code, string Message, ErrorType Type)
{
    public static readonly Error None = new(string.Empty, string.Empty, ErrorType.None);

    public static Error Validation(string code, string message) => new(code, message, ErrorType.Validation);
    public static Error NotFound(string code, string message) => new(code, message, ErrorType.NotFound);
    public static Error Conflict(string code, string message) => new(code, message, ErrorType.Conflict);
    public static Error Business(string code, string message) => new(code, message, ErrorType.Business);
    public static Error Unauthorized(string code, string message) => new(code, message, ErrorType.Unauthorized);
    public static Error Internal(string code, string message) => new(code, message, ErrorType.Internal);
}
```

## HTTP Result Mapping (C# 14 extension members, Api layer)

```csharp
public static class ResultHttpExtensions
{
    extension(Result result)
    {
        public IResult ToHttpResult() => result.IsSuccess
            ? Results.Ok()
            : ToProblem(result.Error);

        public IResult ToNoContentResult() => result.IsSuccess
            ? Results.NoContent()
            : ToProblem(result.Error);
    }

    extension<T>(Result<T> result)
    {
        public IResult ToHttpResult() => result.IsSuccess
            ? Results.Ok(result.Value)
            : ToProblem(result.Error);

        public IResult ToCreatedResult(Func<T, string> location) => result.IsSuccess
            ? Results.Created(location(result.Value), result.Value)
            : ToProblem(result.Error);
    }

    private static IResult ToProblem(Error error) => error.Type switch
    {
        ErrorType.Validation => Results.ValidationProblem(new Dictionary<string, string[]> { [error.Code] = [error.Message] }),
        ErrorType.NotFound => Results.Problem(error.Message, statusCode: StatusCodes.Status404NotFound, title: error.Code),
        ErrorType.Conflict => Results.Problem(error.Message, statusCode: StatusCodes.Status409Conflict, title: error.Code),
        ErrorType.Business => Results.Problem(error.Message, statusCode: StatusCodes.Status422UnprocessableEntity, title: error.Code),
        ErrorType.Unauthorized => Results.Problem(error.Message, statusCode: StatusCodes.Status401Unauthorized, title: error.Code),
        _ => Results.Problem(error.Message, statusCode: StatusCodes.Status500InternalServerError, title: error.Code),
    };
}
```

## Dispatcher Interfaces

```csharp
public interface ICommand;
public interface IQuery<TResult>;

public interface ICommandHandler<in TCommand> where TCommand : ICommand
{
    Task HandleAsync(TCommand command, CancellationToken ct);
}

public interface ICommandHandler<in TCommand, TResult> where TCommand : ICommand
{
    Task<TResult> HandleAsync(TCommand command, CancellationToken ct);
}

public interface IQueryHandler<in TQuery, TResult> where TQuery : IQuery<TResult>
{
    Task<TResult> HandleAsync(TQuery query, CancellationToken ct);
}

public interface ICommandQueryDispatcher
{
    Task DispatchAsync<TCommand>(TCommand command, CancellationToken ct) where TCommand : ICommand;
    Task<TResult> DispatchAsync<TCommand, TResult>(TCommand command, CancellationToken ct) where TCommand : ICommand;
    Task<TResult> QueryAsync<TQuery, TResult>(TQuery query, CancellationToken ct) where TQuery : IQuery<TResult>;
}
```

## Dispatcher Implementation

Resolves the handler from DI by convention — no reflection over assembly scanning at
request time, just a `GetRequiredService` per dispatch.

```csharp
public sealed class CommandQueryDispatcher(IServiceProvider services) : ICommandQueryDispatcher
{
    public Task DispatchAsync<TCommand>(TCommand command, CancellationToken ct) where TCommand : ICommand =>
        services.GetRequiredService<ICommandHandler<TCommand>>().HandleAsync(command, ct);

    public async Task<TResult> DispatchAsync<TCommand, TResult>(TCommand command, CancellationToken ct)
        where TCommand : ICommand
    {
        if (services.GetService<ICommandValidator<TCommand>>() is { } validator)
        {
            var validation = await validator.ValidateAsync(command, ct);
            if (validation.IsFailure)
                return (TResult)(object)Result.Failure(validation.Error); // TResult constrained to Result/Result<T> by convention
        }

        return await services.GetRequiredService<ICommandHandler<TCommand, TResult>>().HandleAsync(command, ct);
    }

    public Task<TResult> QueryAsync<TQuery, TResult>(TQuery query, CancellationToken ct) where TQuery : IQuery<TResult> =>
        services.GetRequiredService<IQueryHandler<TQuery, TResult>>().HandleAsync(query, ct);
}
```

The cast in `DispatchAsync<TCommand, TResult>` is the one wart of the hand-rolled
version — it works because every command handler in the codebase returns `Result` or
`Result<T>` by convention, but the compiler can't prove it. If that bothers the team,
constrain `TResult : IResult` with a shared marker interface implemented by both
`Result` and `Result<T>`, and drop the cast for a proper pattern match.

## Validator Base Class

```csharp
public interface ICommandValidator<in TCommand>
{
    Task<Result> ValidateAsync(TCommand command, CancellationToken ct);
}

public abstract class CommandValidator<TCommand> : ICommandValidator<TCommand>
{
    public virtual Task<Result> ValidateAsync(TCommand command, CancellationToken ct) =>
        Task.FromResult(Validate(command));

    protected virtual Result Validate(TCommand command) => Result.Success();

    protected static Result ValidateRequired(string? value, string field, string code) =>
        string.IsNullOrWhiteSpace(value)
            ? Result.Failure(Error.Validation(code, $"{field} is required"))
            : Result.Success();

    protected static Result ValidateLength(string value, string field, int min, int max, string code) =>
        value.Length < min || value.Length > max
            ? Result.Failure(Error.Validation(code, $"{field} must be between {min} and {max} characters"))
            : Result.Success();

    protected static Result CombineResults(params ReadOnlySpan<Result> results)
    {
        foreach (var r in results)
            if (r.IsFailure) return r;
        return Result.Success();
    }
}
```

## DI Registration (Scrutor assembly scanning, or hand-write it for a small codebase)

```csharp
public static class DispatcherRegistration
{
    public static IServiceCollection AddCommandQueryHandlers(this IServiceCollection services, Assembly assembly)
    {
        services.AddScoped<ICommandQueryDispatcher, CommandQueryDispatcher>();

        services.Scan(scan => scan.FromAssemblies(assembly)
            .AddClasses(c => c.AssignableTo(typeof(ICommandHandler<>)))
                .AsImplementedInterfaces().WithScopedLifetime()
            .AddClasses(c => c.AssignableTo(typeof(ICommandHandler<,>)))
                .AsImplementedInterfaces().WithScopedLifetime()
            .AddClasses(c => c.AssignableTo(typeof(IQueryHandler<,>)))
                .AsImplementedInterfaces().WithScopedLifetime()
            .AddClasses(c => c.AssignableTo(typeof(ICommandValidator<>)))
                .AsImplementedInterfaces().WithScopedLifetime());

        return services;
    }
}
```

`Scan` above is from the `Scrutor` package (MIT-licensed, no commercial tier) — the
one dependency worth adding, since hand-writing `AddScoped<IFooHandler, Foo>()` for
every handler doesn't scale past a handful of features.

## Rules

- Always pair validator + handler for commands returning `Result`/`Result<T>` — a validator without a handler won't execute, and the dispatcher above only calls the validator for the `TCommand, TResult` overload, not the void-returning one.
- Validators own business-rule validation — cross-field logic, state guards, uniqueness. Request-DTO data annotations (or FluentValidation) own format. Don't duplicate a format check in both places.
- Do not throw exceptions for expected business failures — always return `Result`/`Result<T>`. Reserve exceptions for genuinely exceptional, unrecoverable conditions.
- Prefer explicit `if (result.IsFailure) return ...` propagation in handlers for readability over chaining combinators; save `Map`/`Bind`-style pipelines for domain code where the flow is short and linear.
