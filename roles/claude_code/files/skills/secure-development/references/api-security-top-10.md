# OWASP API Security Top 10 (2023) — Build Checklist

Still the latest edition as of November 2026. Source:
https://owasp.org/API-Security/ — re-check there for a newer edition.

| # | Risk | Ask while building |
|---|---|---|
| API1 | Broken Object Level Authorization | Does every endpoint that takes an object ID check that the caller (and their tenant) may access that object? |
| API2 | Broken Authentication | Are tokens validated fully (signature, issuer, audience, expiry)? Are credential and token endpoints rate-limited? |
| API3 | Broken Object Property Level Authorization | Do responses return only fields the caller may see? Do updates accept only fields the caller may change (no mass assignment)? |
| API4 | Unrestricted Resource Consumption | Are there limits on page size, payload size, upload size, query complexity, and request rate per client and tenant? |
| API5 | Broken Function Level Authorization | Are admin and privileged operations checked by role server-side, not hidden only in the UI? |
| API6 | Unrestricted Access to Sensitive Business Flows | Can a flow (sign-up, export, bulk actions) be automated abusively? Are there business-level limits? |
| API7 | Server Side Request Forgery | Does any endpoint fetch a URL supplied by the caller (webhooks, imports)? Is it restricted to allowed hosts and blocked from internal networks? |
| API8 | Security Misconfiguration | CORS restrictive, security headers set, verbose errors off, unused HTTP methods disabled? |
| API9 | Improper Inventory Management | Are all API versions and environments documented, and old versions retired? Are test endpoints unreachable in production? |
| API10 | Unsafe Consumption of APIs | Are responses from third-party APIs (including customer systems) validated like user input, with timeouts and TLS verification? |

Integrations that pull customer data (see the data-connectors skill) fall under API10
and API7: treat every external response as untrusted.
