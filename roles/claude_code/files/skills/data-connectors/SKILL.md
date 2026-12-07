---
name: data-connectors
description: >
  Design, build, and review connectors that ingest data from external sources into a
  product's own data model: file imports (Excel, CSV), REST APIs, and specific systems
  such as AFAS Profit. Covers canonical mapping, data minimisation, incremental and
  idempotent sync, validation with customer-facing error reports, secrets handling, and
  connectors that run both hosted and on the customer's own infrastructure. Use this
  skill whenever the user wants to import, sync, integrate, or connect data from a
  file, API, or third-party system — "add an AFAS connector", "let customers upload an
  Excel file", "sync employees from X", "why does this CSV import break" — even if they
  only name the source system. Language-neutral: pair it with the relevant stack skill
  for the code itself.
---

# Data Connectors

A connector's job is to get the right data into the product's own model, reliably and
repeatably, while taking as little as possible. Getting rows to load is the easy part;
the work is in mapping, validation, re-runs, and failures the customer can act on.

## Checklist

Copy this into your response and tick items off as you go:

```
- [ ] 1. Source profile and field mapping to the canonical model
- [ ] 2. Data minimisation
- [ ] 3. Sync strategy: full, incremental, idempotent
- [ ] 4. Validation and error reporting
- [ ] 5. Secrets, logging, and deployment constraints
- [ ] 6. Verification
```

### Load references only when they apply

- `references/file-imports.md` — Excel or CSV uploads, exports, or file drops.
- `references/api-connectors.md` — any HTTP/REST API source.
- `references/afas.md` — AFAS Profit (read together with `api-connectors.md`).

## 1. Source profile and mapping

- Profile the source: entities, keys, update frequency, volume, history available, how
  deletions show up (hard delete, status flag, or not at all).
- Map source fields to the product's canonical model, never the reverse. The canonical
  model must not change shape to fit one source.
- Write the mapping down per connector (source field → canonical field, type,
  transformation, required or optional). Keep it next to the connector code.
- Identify the stable external key per entity; store it so later syncs can match rows.
- Decide how codes and lookups translate (e.g. a source's absence types or department
  codes to canonical values) and what happens with unknown codes.

## 2. Data minimisation

- Fetch only fields the product actually uses. If the source offers more (e.g.
  medical details, salaries, home addresses), leave them out at the source query or
  file template, not after loading.
- Drop or pseudonymise direct identifiers as early as the product allows.
- Record in the mapping why each personal-data field is needed.

## 3. Sync strategy

- **Idempotent**: loading the same input twice gives the same result. Upsert on the
  external key; never blind-insert.
- **Incremental** where the source allows it: a watermark (last-modified timestamp or
  sequence) stored per customer and source, advanced only after a successful load.
  Overlap the window slightly to catch late updates; idempotency makes that safe.
- **Full reload** as a fallback and for detecting deletions when the source has no
  delete signal.
- Load into a staging area first, validate, then apply in one step so a failed run
  never leaves half-applied data.

## 4. Validation and error reporting

- Validate types, required fields, ranges, referential integrity (e.g. an absence
  record for an unknown employee), and duplicates before applying.
- Decide per rule: reject the whole run, quarantine the row, or accept with a warning.
  Never skip silently.
- Produce an error report the customer can act on: row or record reference, field,
  value, and what is expected — in the customer's language, without exposing other
  people's data.
- Keep run history: start, end, counts (read, applied, rejected), and outcome.

## 5. Secrets, logging, deployment

- Customer credentials and tokens live in a secret store, never in code, config files,
  logs, or error messages.
- Logs contain counts, run IDs, and error categories — not personal data or payloads.
- The connector must run in every delivery model the product supports, including on
  customer infrastructure. No hard dependency on services only available in the hosted
  environment; configuration through settings, not code changes.
- Network access: document which outbound hosts the connector needs, so on-premise
  customers can allow them.

## 6. Verification

Before calling a connector done, check:

- The mapping document covers every loaded field, and no unused field is fetched.
- A run against a sample file or test environment loads the expected counts.
- Running the same input twice changes nothing the second time.
- An incremental run after a source change picks up exactly that change.
- Invalid input produces the expected rejections and a readable error report.
- No secrets or personal data appear in logs (search the run's log output).
- Every triggered reference's checklist items are covered.

If a check fails, go back to the step that owns it and fix it there.
