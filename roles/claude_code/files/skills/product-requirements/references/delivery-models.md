# Delivery Models — Hosted, Self-Hosted, Hybrid

Use these as prompts for questions and requirements, not as a list to copy wholesale.
Record the *need*; leave the technical solution open.

## Decide the delivery models first

- Which models are in scope at launch: hosted (multi-tenant), dedicated hosted
  (single-tenant), customer-hosted (on-premise / private cloud), or a hybrid where
  some components run at the customer?
- If customer-hosted is "possible later", make "nothing in the hosted product may
  prevent customer-hosted delivery" an explicit requirement now. Retrofitting it is
  far more expensive than designing for it.
- Who operates each model: you, the customer, or a partner? That decides support,
  monitoring, and upgrade requirements.

## Requirements every customer-hosted option raises

- Installation and upgrade: who performs them, how long they may take, rollback.
- Restricted networks: does it need to work fully offline or air-gapped? How do
  updates, reference data, and model updates reach it?
- No dependency on services only available in your hosted environment.
- Telemetry and support access: what may leave the customer's site, if anything?
- Minimum infrastructure the customer must provide, stated as capacity, not products.
- Licensing and entitlement checks that work without phoning home (if offline).
- Version skew: how many versions back do you support?

## Data placement

- Where each data category lives per model (hosted region, customer site).
- Data residency obligations (e.g. EU-only).
- Features that need data from many customers (benchmarks, shared models): how do they
  work when some customers keep their data on-premise? Options to raise with the user:
  exclude those customers, share only aggregated or anonymised outputs, or train
  locally and share model updates only. This is a scope decision — prioritise it.

## Hosted-product basics

- Tenancy isolation guarantees between customers.
- Sign-up, onboarding, trial, and offboarding (including data export and deletion).
- Plans, billing, usage limits.
- Roles and permissions (see Identity and access below).
- Audit log of who did what; admin/back-office needs.
- Availability, backup, and restore targets (as NFRs with numbers).

## Identity and access

Capture login needs per customer segment as requirements; leave the choice of identity
product to implementation, but record constraints that rule options out.

- Login methods, each with its own MoSCoW priority: own accounts (with MFA or
  passkeys) for customers without an identity provider; single sign-on via OpenID
  Connect; single sign-on via SAML 2.0; sign-in inside host apps (e.g. Microsoft Teams)
  if that channel is in scope.
- User lifecycle: automatic provisioning and deprovisioning via SCIM 2.0, or manual
  user management? Enterprise customers expect access to end when an employee leaves.
- Roles: managed in the product, or derived from groups/claims in the customer's
  identity provider?
- Tenant routing: how does the product know which tenant's identity provider to use
  (e.g. verified email domains)? Domain ownership must be verified.
- Fallback: an emergency admin path per tenant for when their identity provider is
  down or misconfigured.
- MFA: enforced by the product, or delegated to the customer's identity provider — and
  if delegated, is it verified?
- Delivery-model constraint: if customer-hosted delivery is in scope, login must work
  there without depending on your hosted environment or the internet. Identity
  services that are only offered as a cloud service then can't be the only option.
- Marketing claims: describe federation by protocol — "any identity provider supporting
  OpenID Connect or SAML 2.0" — and name only providers that were actually tested.
  "Connect any OAuth" is inaccurate: OAuth 2.0 is for authorisation, not login.
