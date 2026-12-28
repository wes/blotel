# Blotel

**Blood + OTel.** Self-hosted, multi-tenant observability in one binary,
written in [Blood](https://github.com/anomalyco/blood). A Maple-style
service monitor that ingests standard OpenTelemetry (OTLP) and stores
everything in SQLite, so it deploys to a single machine with nothing else
to run. Apache-2.0 licensed — the open-source one.

- **Traces** — OTLP/HTTP protobuf ingest, trace search, waterfall view.
- **Service monitoring** — per-service RED metrics (rate, errors, duration
  p50/p95/p99), operations breakdown, volume sparklines, all derived from spans.
- **Logs** — OTLP logs ingest, severity/service/text search, per-trace log
  correlation, volume histogram.
- **Metrics** — OTLP gauges, sums and histograms, with a metric browser and charts.
- **Log archives** — logs past retention are exported to gzipped NDJSON files
  on disk (query them with `jq`, DuckDB, anything that reads JSON lines),
  then pruned from the hot store; spans and metrics past retention are pruned.
- **Uptime monitors** — HTTP checks on an interval with a consecutive-failure
  threshold, latency history, and up/down state.
- **Multi-tenant** — organizations with members, sessions, per-org ingest keys,
  per-org retention; every row and every query is org-scoped.

## Run it

### Local dev (no Docker)

Needs the [Blood toolchain](https://github.com/anomalyco/blood#get-started).

```sh
blood run            # serves on http://localhost:4318, data in ./data
```

Open http://localhost:4318, create the first admin + org on the setup page,
then mint an ingest key under **Settings**.

### Docker

```sh
docker compose up --build
```

One container, one port (4318: dashboard **and** OTLP ingest), one volume
(`/data`: the SQLite database plus log archives).

### Configuration

| Env var | Default | Meaning |
|---|---|---|
| `BLOTEL_PORT` | `4318` | HTTP port for dashboard + ingest |
| `BLOTEL_DATA_DIR` | `./data` | SQLite file and archive directory |

Log retention (days, per org) is set in the dashboard under Settings.

## Point your OpenTelemetry SDK at it

Blotel speaks OTLP/HTTP protobuf (the default of every official OTel SDK),
optionally gzip-compressed, on the standard paths `/v1/traces`, `/v1/logs`
and `/v1/metrics`. Auth is an org ingest key, sent as a bearer token or an
`x-blotel-ingest-key` header:

```sh
export OTEL_EXPORTER_OTLP_ENDPOINT=http://localhost:4318
export OTEL_EXPORTER_OTLP_PROTOCOL=http/protobuf
export OTEL_EXPORTER_OTLP_HEADERS="x-blotel-ingest-key=blotel_ik_..."
export OTEL_SERVICE_NAME=my-service
```

That is the whole integration: any library that exports OTLP over HTTP works
(Node, Python, Go, Java, Rust, .NET, Ruby, PHP, the Collector, …). To route
an existing pipeline, add an `otlphttp` exporter to your OpenTelemetry
Collector pointing at the same endpoint. OTLP/gRPC is not served; configure
`http/protobuf` (SDK default) instead.

## Architecture

```
┌────────────────────────── one process ──────────────────────────┐
│  HTTP :4318                                                     │
│  ├─ /v1/{traces,logs,metrics}   OTLP protobuf ingest (gzip ok)  │
│  ├─ /app/*                      server-rendered dashboard       │
│  ├─ /health                     liveness                        │
│  background tasks                                               │
│  ├─ monitor prober   every 10s, due HTTP checks                 │
│  └─ retention job    every 10min, archive + prune               │
│  storage: SQLite (WAL) + gzipped NDJSON archives in /data       │
└─────────────────────────────────────────────────────────────────┘
```

- `otlp.blood` decodes OTLP logs/metrics requests over `pkg/proto`
  (`pkg/otel` supplies the trace request decoder).
- `store.blood` / `query.blood` are the write and read sides over `pkg/sql`
  with `sql.sqlite` (WAL, one writer, pooled readers).
- `monitors.blood` probes with the `pkg/http` client (private IPs and plain
  HTTP are allowed on purpose: it is a self-hosted internal monitor).
- `archive.blood` exports expired logs to `/data/archives/org_<id>/*.ndjson.gz`.
- `web.blood` + `pages.blood` + `ui.blood` render the dashboard with
  `pkg/html` (no JS framework; the only client-side anything is CSS).

## Tests

```sh
blood test     # 17 tests: decoders, auth, storage, monitors, archives,
               # plus end-to-end loopback HTTP (ingest with auth, login, pages)
blood check && blood lint
```

## Honest limitations (v0)

- Blood is pre-alpha; its TLS/crypto are unaudited. Run Blotel on plain HTTP
  behind your own TLS-terminating proxy (Caddy, nginx, Traefik).
- Passwords are salted iterated BLAKE3, not argon2; sessions are random
  tokens stored hashed. Fine for a small self-hosted team tool, not an IdP.
- OTLP/JSON and OTLP/gRPC ingest are not implemented (protobuf over HTTP is
  the SDK default everywhere).
- Alerting/notification channels, SLOs and status pages are not built yet;
  monitor state lives in the dashboard.
- Histogram metrics store count/sum/avg (no bucket-level percentiles).
- SQLite on one machine: comfortable for small-team telemetry volumes, not a
  ClickHouse replacement.

## License

Blotel is [Apache-2.0](LICENSE): genuinely open source, self-host everything
free forever — all features, no caps, no feature gates. A hosted cloud is
planned at [blotel.dev](https://blotel.dev); its marketing site and control
plane live in a separate repository, not in this one.
