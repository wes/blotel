# Blotel

Self-hosted, multi-tenant observability (OTLP traces/logs/metrics, uptime
monitors, log archives) in one Blood binary on SQLite. See README.md for the
feature map and architecture.

- This is a Blood package (`package.blood` + `.blood` files). Run `blood guide`
  for syntax/laws, `blood guide std` for typed stdlib signatures.
- Iterate with `blood test`; finish with `blood check && blood lint` and
  `blood build blotel.main -o /tmp/blotel` for the binary.
- File map: `db.blood` schema/helpers · `auth.blood` users/sessions/keys ·
  `otlp.blood` OTLP logs+metrics decoders · `ingest.blood` OTLP endpoints ·
  `store.blood` writes · `query.blood` reads · `monitors.blood` uptime checks ·
  `archive.blood` retention/archives · `ui.blood`+`pages.blood`+`web.blood`
  dashboard · `main.blood` entrypoint/workers/e2e tests. The blotel.dev
  marketing site and cloud control plane live in the separate `blotel-cloud`
  repo (`~/Sites/blotel-cloud`), not here.
- The published `otel` package (v0.0.25) models traces only; logs/metrics
  requests are decoded in `otlp.blood` over `pkg/proto`. Do not import
  `otel.LogRecord`/`otel.Metric` — they do not exist in the locked dep.
- `.blood-checkout/` is a reference clone of the Blood repo (not part of this
  package); handy for reading `pkg/*` sources.
