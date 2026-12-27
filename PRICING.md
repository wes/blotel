# Blotel pricing

Positioning: **the truly open-source alternative** in the Maple-style
observability space. Maple is FSL-1.1 source-available and charges
$39/mo + $0.15/GB on its cloud; Blotel is Apache-2.0 and its cloud sells
convenience and isolation, not access to the software.

## Open Source — $0

Self-host with Docker or one binary. Apache-2.0, all features, no caps,
no feature gates, community support. This is the adoption funnel: the
self-hosted product *is* the product.

## Cloud Starter — $15/mo

For a solo dev or small project that doesn't want to run anything.

- 1 organization, unlimited team members
- 25 GB ingest/month pooled across traces, logs and metrics
- 14-day hot retention, gzipped NDJSON log archives included (downloadable)
- 20 uptime monitors, 60 s minimum interval
- $0.10/GB ingest overage

## Cloud Pro — $39/mo

Matches Maple's entry price with roughly 3× looser metering.

- Everything in Starter
- 100 GB ingest/month pooled
- 90-day hot retention
- 100 uptime monitors, 30 s minimum interval
- $0.08/GB ingest overage
- Priority support

## Dedicated — from $99/mo

Blotel's architecture (one node, one SQLite file per instance) makes
single-tenant hosting the honest scale story — and a feature:

- Your own isolated instance in its own microVM: no shared storage,
  no noisy neighbors
- Your data is one SQLite file + archive directory — exportable on
  request, zero lock-in
- Custom domain, TLS, backups, uptime SLA
- Sizing (vCPU/RAM/disk) priced per instance

## Notes for implementation

- Metering: ingest bytes are already counted per org at the OTLP
  endpoints; add a monthly rollup table and a usage page before launching
  paid plans.
- Soft limits first: warn at 80%, throttle (429 + Retry-After, which OTel
  SDKs honor and retry) at the cap; never silently drop a paying
  customer's data.
- Retention is already per-org (`orgs.retention_days`); plans just set it.
- Monitor counts and member counts are plan fields on the org row.
- Billing: Stripe subscriptions + metered usage items; invoice overage
  monthly in arrears.
