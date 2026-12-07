# AFAS Profit (REST)

Based on AFAS's own help pages (verified November 2026). AFAS changes its API over
time: before building, re-check the official pages listed at the end, especially
authentication.

## How access works

- Data comes from **GetConnectors**: queries defined in the customer's Profit
  environment. The customer (or their AFAS consultant) creates or enables the
  GetConnectors your connector needs.
- GetConnectors (and UpdateConnectors) are only callable when activated in an **app
  connector** in the customer's environment. The customer's AFAS administrator gives
  you the **environment ID** and a **token** for that app connector.
- Ship a list of required GetConnectors with their fields to the customer as part of
  onboarding; include only fields the product needs (data minimisation applies here,
  in the GetConnector definition).
- **AFAS Connect** is AFAS's developer test platform; its account is separate from
  other AFAS accounts.

## Base URLs per environment

```
Production: https://<environmentId>.rest.afas.online/profitrestservices
Test:       https://<environmentId>.resttest.afas.online/profitrestservices
Accept:     https://<environmentId>.restaccept.afas.online/profitrestservices
```

Store environment ID and environment type per customer connection.

## Authentication

- Header: `Authorization: AfasToken <base64>` — note the space after `AfasToken`.
- `<base64>` is the Base64 encoding of the full XML token **including its tags**
  (e.g. `<token><version>1</version><data>…</data></token>`), not just the inner value.
  An unencoded token is rejected.
- Optional `Accept-Language` header; without it, messages are in Dutch.
- Check the current help pages for announced changes to authentication; third-party
  sources mention the token method being phased out in the future.

## Calling a GetConnector

```
GET <baseUrl>/connectors/<GetConnectorName>?skip=0&take=1000&orderbyfieldids=<Field>
```

- Response shape: `{ "skip": 0, "take": 1000, "rows": [ … ] }`.
- Without `skip`/`take` you get only the first 100 rows. `skip=-1&take=-1` returns
  everything but is discouraged — page instead.
- Always combine paging with `orderbyfieldids` (prefix `-` for descending) so pages are
  stable.
- AFAS advises keeping columns × rows per call under 150,000 to size `take`.
- Filters: `filterfieldids`, `filtervalues`, and `operatortypes`, with matching order
  across the three. Separate with `,` for AND and `;` for OR. Operator types are
  numeric codes (1–15); look them up on the filtering page rather than guessing.
  URL-encode the values.
- Build and test a URL with filters, sorting, and paging in the AFAS Connect test tool
  before coding it.

## Limits and errors

- Max 75 MB per call, max ~15 minutes per connection, max 2,048 characters per URL.
- Fair-use policy: repeatedly fetching the same large dataset triggers contact from
  AFAS. Use incremental filters (e.g. on a modified-date field in the GetConnector).
- **400/401**: wrong URL, token, or app connector — stop and alert, don't retry.
- **500** from business rules: `X-Profit-Error` response header holds a Base64-encoded
  functional message; decode it for the error report. These are rejections; don't
  retry.
- Retry only on errors above 500 (e.g. temporary locks).

## Official sources

- REST API for developers: https://help.afas.nl/help/NL/SE/App_Cnr_Rest_Api.htm
- Calling a connector via Profit Rest Services:
  https://help.afas.nl/help/NL/SE/App_Cnr_Rest_Call.htm
