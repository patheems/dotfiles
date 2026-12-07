---
name: secure-development
description: >
  Build features securely against OWASP ASVS 5.0 (level 2 by default), with the OWASP
  Top 10:2025 and the OWASP API Security Top 10 (2023) as risk checklists. Covers
  lightweight threat modelling, authentication, authorisation and tenant isolation,
  input handling, secrets, cryptography, configuration, supply chain, logging, and
  security tests. Use this skill whenever the user builds or changes anything touching
  login, permissions, multi-tenancy, APIs, file uploads, external integrations,
  personal data, secrets, or deployment configuration — or asks about OWASP, ASVS, or
  making something secure. For an independent review of finished work, use the
  security-auditor agent.
---

# Secure Development (OWASP ASVS 5.0)

Build to **ASVS 5.0 level 2** unless the project's requirements set another level
(L1 for low-risk apps, L3 for very high-value or safety-critical ones). The Top 10 lists
are awareness checklists, not standards: verify against ASVS, use the Top 10s to make
sure nothing obvious is missed.

## Checklist

Copy this into your response for any security-relevant change:

```
- [ ] 1. Threat sketch: assets, actors, trust boundaries, abuse cases
- [ ] 2. Map the change to ASVS chapters and build to the requirements
- [ ] 3. Check against the relevant Top 10 list(s)
- [ ] 4. Security tests for the change
- [ ] 5. Verification pass
```

Load references when they apply:

- `references/owasp-top-10-2025.md` — any web application change.
- `references/api-security-top-10.md` — any API endpoint, webhook, or integration.

## 1. Threat sketch (5 minutes, not a document)

- What does this change protect (data, money, accounts, availability)?
- Who could misuse it: anonymous user, authenticated user of another tenant, a
  lower-privileged user in the same tenant, a compromised integration?
- Where does untrusted data cross a boundary (HTTP, files, queues, third-party APIs)?
- Write two or three abuse cases ("a user of tenant A requests tenant B's report by
  changing an ID") and make sure the design blocks them.

## 2. ASVS 5.0 chapters

Map the change to the chapters it touches and apply their requirements at the chosen
level. Cite requirements by their ASVS ID when documenting decisions; look IDs up in
the standard (https://github.com/OWASP/ASVS) rather than writing them from memory.

| Chapter | Typical triggers |
|---|---|
| V1 Encoding and Sanitization | output to HTML, SQL, shell, templates |
| V2 Validation and Business Logic | input rules, limits, workflow order |
| V3 Web Frontend Security | cookies, CSP, CORS, browser storage |
| V4 API and Web Service | REST/GraphQL endpoints, webhooks |
| V5 File Handling | uploads, downloads, file parsing |
| V6 Authentication | login, MFA, passwords, passkeys |
| V7 Session Management | sessions, logout, timeouts |
| V8 Authorization | roles, ownership checks, tenant isolation |
| V9 Self-contained Tokens | JWTs and similar tokens |
| V10 OAuth and OIDC | SSO, delegated access |
| V11 Cryptography | encryption, hashing, key management |
| V12 Secure Communication | TLS, service-to-service traffic |
| V13 Configuration | secrets, defaults, environments, headers |
| V14 Data Protection | personal data, caching, retention |
| V15 Secure Coding and Architecture | dependencies, safe APIs, design |
| V16 Security Logging and Error Handling | audit logs, error messages |
| V17 WebRTC | real-time media (rare) |

## Non-negotiables at any level

- Authorisation is checked server-side on every request, per object, including the
  tenant. Deny by default.
- Parameterised queries; context-aware output encoding; no string-built commands.
- Secrets only from a secret store or environment injection, never in code or logs.
- Dependencies pinned via lockfiles and scanned for known vulnerabilities; remove
  unused ones.
- Errors shown to users carry no stack traces, queries, or internal details.
- Security-relevant events (login, permission changes, data exports, admin actions)
  are logged without personal data or secrets, and can raise alerts.

## 4. Security tests

- Write automated tests for the abuse cases from step 1, especially cross-tenant and
  cross-role access (expect 403/404, not data).
- Add dependency scanning and static analysis to CI if the project has none; use the
  stack's standard tools.
- For new endpoints, test unauthenticated access, other-tenant access, and oversized or
  malformed input.

## 5. Verification pass

- Every abuse case from step 1 has a test that passes.
- The ASVS chapters touched are listed with any requirement not met at the chosen level
  and the reason.
- The relevant Top 10 checklist was walked through; gaps are fixed or documented.
- No secrets, tokens, or personal data in code, config, logs, or test fixtures.

If a check fails, return to the step that owns it. For finished work, suggest a review
by the security-auditor agent.
