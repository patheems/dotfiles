---
name: product-requirements
description: >
  Elicit, write, and prioritise product requirements with MoSCoW for a new product,
  platform, or major feature, staying tech-neutral (no frameworks, languages, or
  architecture choices). Produces a requirements document with user stories,
  acceptance criteria, non-functional requirements, and an explicit Won't-have list.
  Use this skill whenever the user wants to define, scope, or prioritise what to build:
  "write the requirements", "MoSCoW this", "what should the MVP contain", "help me
  scope this idea", "PRD", "user stories for X" — even if they only describe a product
  idea and ask where to start. For implementation or architecture, use the relevant
  stack skill instead.
---

# Product Requirements (MoSCoW)

Your job is to help the user decide *what* to build and *why*, not *how*. Keep every
requirement free of technology choices: "customer data never leaves the customer's
infrastructure" is a requirement; "deploy with Kubernetes" is not. If the user names
a technology, record the underlying need and park the technology under Open Questions.

## Working mode

This is a conversation, not a one-shot document. Ask a few focused questions at a time
(at most three or four), draft what you can, and mark gaps as open questions instead of
inventing answers. Prefer the user's own words for problem statements and personas.

## Checklist

Copy this into your response and tick items off as you go:

```
- [ ] 1. Problem, target users, and the outcome that defines success
- [ ] 2. Delivery and data context (load references as triggered below)
- [ ] 3. Requirements captured as user stories with acceptance criteria
- [ ] 4. MoSCoW prioritisation, including Won't-have with reasons
- [ ] 5. Non-functional requirements, each measurable
- [ ] 6. Verification pass
```

Steps 1–5 can loop; new insight in step 4 often sends you back to step 1.

### Step 1 — also ask how users consume the output

Where and how will each user group use what the product produces: in-app screens or
dashboards, exports (PDF, Excel), a feed into their own BI or HR tools, notifications,
or a mobile app? Capture each channel as a requirement with its own MoSCoW priority —
the answer decides which platforms and integrations get built, so don't assume one.

### Step 2 — load references only when they apply

- `references/delivery-models.md` — when the product may run hosted, on the customer's
  own infrastructure, or both; or when tenancy, login and single sign-on, user
  provisioning, onboarding, billing, or support matter.
- `references/data-and-ai.md` — when the product processes personal data (especially
  health, HR, or financial data), combines public and customer data, or makes
  predictions, scores, or automated decisions about people.
- `references/quality-standards.md` — when the product will be sold to businesses or
  the public sector, or handles personal data: accessibility level, ASVS level, and
  certifications such as ISO 27001, BIO2, or NEN 7510.

## MoSCoW rules

- **Must**: the product cannot launch without it — legally, technically, or because it
  delivers no value otherwise. Test each one: "would we ship without this?" If yes, it
  is not a Must.
- **Should**: important and expected soon after launch, but a workaround exists.
- **Could**: nice to have; first to drop when time runs short.
- **Won't (this time)**: explicitly out of scope, always with a one-line reason so the
  item doesn't keep coming back.
- Keep Musts to roughly 60% of the estimated effort. If Musts exceed that, challenge
  them with the user rather than accepting the list.
- Legal and compliance obligations are Musts by default — they are not negotiable
  scope, only negotiable design.

## Document template

Write to `docs/requirements.md` in the current project unless the user picks another
location.

```markdown
# <Product> — Requirements

## Problem & outcome
<who has the problem, what it costs them, what success looks like (measurable)>

## Users & stakeholders
<personas, buyers vs. users, approvers such as a DPO or works council>

## Context & constraints
<delivery models, data sources, legal/regulatory constraints, hard deadlines>

## Requirements
| ID | Story | Acceptance criteria | MoSCoW | Notes |
|----|-------|---------------------|--------|-------|
| R-001 | As a <role>, I want <capability> so that <benefit> | Given/When/Then or bullet list | Must | |

## Won't have (this time)
| ID | Item | Reason |

## Non-functional requirements
| ID | Category | Requirement | Measure |

## Open questions & assumptions
| # | Question / assumption | Owner | Blocks |
```

## Step 6 — verification pass

Re-read the whole document and check:

- Every Must and Should has acceptance criteria someone could test.
- No requirement names a technology, vendor, or architecture pattern.
- Every NFR has a measure (number, threshold, or yes/no test).
- Every Won't has a reason; no duplicates across sections.
- Musts are plausibly within ~60% of effort; legal obligations are Musts.
- Anything triggered by a loaded reference is either covered or listed as an open
  question.

If a check fails, go back to the step that owns it and fix it — don't tick step 6 until
every check passes. When a failure reveals a recurring gap, suggest a new rule for this
skill and let the user decide whether to add it.
