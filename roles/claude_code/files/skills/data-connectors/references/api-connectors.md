# API Connectors (HTTP/REST)

## Authentication

- Support the auth methods the source offers; prefer short-lived tokens (OAuth client
  credentials) over long-lived static keys when both exist.
- Store credentials per customer and environment in the secret store; support rotation
  without redeploying.
- Distinguish auth failures (401/403) from other errors: stop the run, mark the
  connection as needing attention, and tell the customer — don't retry in a loop.

## Pagination

- Always paginate, even if the current dataset fits in one page.
- Use a stable sort order (a unique key or a timestamp plus key) with offset paging;
  without it, rows shift between pages and get skipped or duplicated.
- Prefer cursor or keyset paging when the API offers it.
- Stop on an empty or short page, and guard against infinite loops (max pages).

## Incremental fetching

- Filter on a last-modified field when the API exposes one; store the watermark and
  overlap slightly (see SKILL.md step 3).
- If there is no last-modified field, fall back to periodic full reloads and diff.

## Limits, retries, timeouts

- Respect documented rate limits and fair-use policies; throttle proactively.
- Retry only transient failures (429, 502, 503, 504, timeouts, and other 5xx the API
  documents as transient) with exponential backoff and jitter; honour `Retry-After`.
- Don't retry 4xx validation or business-rule errors — report them.
- Set connect and read timeouts explicitly; never rely on defaults.
- Keep requests within documented size limits (URL length, payload size).

## Partial failures

- A failure mid-run must not advance the watermark or apply staged data.
- Make runs resumable from the last completed page when runs are long.

## Testing

- Use the vendor's test or sandbox environment where one exists.
- Record representative responses (with personal data removed) as fixtures for
  automated tests of mapping and paging logic.
