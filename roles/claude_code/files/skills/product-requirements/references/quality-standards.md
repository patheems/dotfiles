# Quality and Compliance Standards

Prompts for non-functional requirements that customers check before buying. Record
the chosen level as a requirement; leave how to meet it to implementation.

## Accessibility

- Target level: WCAG 2.2 AA is the sensible default. EN 301 549 v4.1.1 references
  WCAG 2.2; legal harmonisation in the EU is pending (no date announced as of November
  2026).
- Required when selling to the public sector (procurement asks for EN 301 549
  conformance and often an independent audit report) and likely under the European
  Accessibility Act for consumer-facing services.
- Scope: web app, mobile apps, generated documents (PDF/Excel exports), documentation.

## Application security

- OWASP ASVS 5.0 level: L1 (low risk), L2 (default for business apps handling personal
  data), L3 (very high value or critical).
- Penetration test before launch and after major changes; who performs it and how often.
- Vulnerability disclosure: a published security contact (e.g. `security.txt`).

## Information security certifications and frameworks

Ask which customers require which; each adds real cost, so make them explicit scope
decisions:

- **ISO/IEC 27001**: the general ISMS certification most business customers ask about.
- **BIO2** (Baseline Informatiebeveiliging Overheid): the Dutch government baseline;
  public-sector customers expect suppliers to meet it.
- **NEN 7510**: Dutch information security standard for healthcare; relevant when
  customers are care providers or handle medical data (e.g. occupational health
  services).
- **SOC 2**: mostly asked by US customers.

## Privacy

- GDPR obligations are covered in `data-and-ai.md`; reference them here as Musts.
