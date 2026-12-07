# OWASP Top 10:2025 — Build Checklist

Final since January 2026; supersedes the 2021 edition. Source:
https://owasp.org/projects/top-ten — re-check category details there when in doubt.

| # | Category | Ask while building |
|---|---|---|
| A01 | Broken Access Control | Is every object access checked for owner, role, and tenant server-side? Can a user change an ID, path, or parameter to reach someone else's data? Are server-side requests to user-supplied URLs restricted (SSRF)? |
| A02 | Security Misconfiguration | Are defaults hardened (debug off, sample accounts removed, security headers, least-privilege cloud and database roles)? Is configuration the same and reviewed across environments? |
| A03 | Software Supply Chain Failures | Are dependencies pinned, scanned, and from trusted sources? Is the build reproducible and the CI pipeline protected? Is there an SBOM when customers ask? |
| A04 | Cryptographic Failures | Is sensitive data encrypted in transit and at rest with current algorithms and managed keys? Are passwords hashed with a slow, salted algorithm? |
| A05 | Injection | Are queries parameterised, output encoded per context, and commands never built from strings? Includes SQL, NoSQL, OS command, LDAP, template, and XSS. |
| A06 | Insecure Design | Were abuse cases considered before building? Are limits on business flows (rates, amounts, steps) part of the design? |
| A07 | Authentication Failures | MFA available? Brute-force protection? Session IDs rotated on login, invalidated on logout? Password managers and passkeys supported? |
| A08 | Software or Data Integrity Failures | Are updates, plugins, and serialized data verified before use? No deserialization of untrusted data into objects? |
| A09 | Security Logging and Alerting Failures | Are security events logged with enough context to investigate, without secrets or personal data? Do critical events raise an alert someone sees? |
| A10 | Mishandling of Exceptional Conditions | Do errors fail closed (deny) rather than open? Are timeouts, partial failures, and unexpected input handled without leaking details or leaving inconsistent state? |
