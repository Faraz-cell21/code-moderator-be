# Technical decisions and deployment blueprint

The decisions below guide local implementation. Verification of future services remains pending. No hosted account, paid service, model download or Docker daemon access is required to read or edit the projects.

The [Phase 0 review](../phases/00.md) records the accepted baseline, dependencies and verification schedule.

## Decisions

| Area | Decision | Verification before enablement |
| --- | --- | --- |
| Runtime | Python 3.13.13, FastAPI, Pydantic v2, SQLAlchemy 2 and Alembic. Docker owns all Python installs, migrations, workers and tests. | Build pinned images and verify clean database migration and restore. No host virtual environment. |
| Jobs | Celery and Redis. PostgreSQL job rows double as transactional outbox with dispatch leases. Queue only IDs, use JSON and recover expired leases. | Kill worker after insert and after dispatch. Redelivery must commit one result. Retry transient failures twice with 2 and 8 second delays. |
| Login | One local owner, Argon2id password hashing, opaque 256-bit random sessions with digest only in PostgreSQL. HttpOnly, SameSite=Lax cookie at /, Secure on TLS. Allow HTTP only on loopback. | Rotate on login, expire after 30 minutes idle or 12 hours absolute. Verify Origin, CSRF, logout, bootstrap race and throttle after five failed logins per 15 minutes per account and IP. |
| Storage | Local filesystem adapter over Docker volume /data/artifacts. Worker writes by temporary file and atomic rename. API reads after authorization and checksum validation. | Reject traversal, corrupted checksums and stale or cross-project IDs. Keep S3 adapter optional for later. |
| Generation | Default disabled. Use deterministic fixtures in tests. Optional Groq adapter uses openai/gpt-oss-20b only with confirmed free account limits, explicit project consent and server key. | Check structured output on fixtures, redact inputs, cap usage at remaining free quota and refuse unknown quotas. On 429, outage or missing key keep local search and rules. No paid fallback. |
| Retrieval | Local MiniLM pinned in retrieval spec, PostgreSQL 17 FTS, BM25, pgvector and RRF. Reranker off initially. | Record CPU latency, memory, model checksum and held-out quality before changing defaults. |
| Source | Local ZIP first. Later GitHub App with short-lived repository-specific read tokens. Explicit separate permission for branch creation and PR. Git CLI only in trusted adapters. | Revoke binding, reject stale SHA and verify no pushes, merges or network calls in local mode. |
| Execution | LangGraph, typed Pydantic tools and isolated rootless Docker broker. All repository commands disabled initially. | Demonstrate cancellation, resource limits and malicious input rejection before enabling on fixtures. |
| Browser | React, TypeScript, Vite, Query, Router, React Hook Form, Zod, Tailwind and shadcn/ui. Load Monaco and React Flow only on relevant routes. | Verify keyboard alternatives, SSE reconnect, responsive layout and no credentials in the bundle. |

Check [Groq free plan limits](https://console.groq.com/docs/rate-limits) and account eligibility before opt-in. Enabling Groq sends selected redacted text off the machine. Entirely local mode omits live generative features.

## Service placement

| Environment | Entry point and processes | Data and restrictions |
| --- | --- | --- |
| Local now | Vite on 127.0.0.1 port 5173 proxies /api to FastAPI on loopback port 8000. Docker Compose owns API, worker, db and redis. | Private data network and named volumes. No sandbox, provider calls, public listeners or external telemetry. |
| Test | Isolated Docker test target for unit tests. Separate ephemeral Compose project for future integration tests, Playwright against fixture API. | Temporary PostgreSQL, Redis and artifact volumes. No real keys, no external provider and no reuse of development state. |
| Staging later | Caddy serves Vite dist over HTTPS, routes /api to private API replicas with SSE buffering off. Separate worker service and isolated runner host. | Persistent internal PostgreSQL and Redis, encrypted artifact volume, synthetic data, restricted access and restore drill. |
| Public portfolio later | Same proxy with automatic TLS, redirects, secure cookies, request limits and read-only sample workspace. | Precomputed traces and patches. Disable signup, uploads, live model calls, execution, writes and publishing at API and proxy. Reset fixtures daily. |

## Secrets, observability and recovery

Only POSTGRES_PASSWORD and APP_DB_PASSWORD need local values for initialization. Use distinct generated secrets in an ignored .env. Compose sets REDIS_URL internally. Worker alone may receive LLM_API_KEY after consent and explicit deployment changes. Keep GitHub private keys in a dedicated integration service. Use mounted secrets later, separate credentials per environment, rotate on exposure and revoke related sessions. Never put credentials in Vite, broker messages, telemetry or image layers.

Use liveness for process health, readiness for database, vector extension and Redis. Add migration compatibility and worker heartbeat gates before Phase 2. Emit structured request, job and execution IDs, redacted errors and OpenTelemetry spans to a local collector. Track queue age, retries, p95, model use, denial counts and cleanup. Alert on missing heartbeat for 60 seconds, oldest job over five minutes or error rate over 2% for five minutes.

Each night freeze writes, drain workers, capture PostgreSQL custom dump and matching artifact volume manifest with SHA-256 checksums. Encrypt copies on separate local media, keep seven daily and four weekly sets. Target 24-hour data loss maximum and four-hour restore. Monthly restore to an empty isolated Compose project, install pgvector, restore database and objects, apply migrations and deletion ledger, invalidate sessions, reconcile leases and rebuild Redis from pending jobs. Verify row counts, sampled digests, citations and readiness before switching traffic.

## Delivery pipeline for later phases

Run locked installs, lint, type checks, unit tests, OpenAPI compatibility, fresh and upgrade migration tests, isolated integration, security fixtures, retrieval regression and Playwright. Scan dependency locks and images for known issues and leaked secrets. Publish versioned images by digest and static assets only after review. Rehearse staging migration, health checks and rollback. Require manual release approval. Roll back images and assets together, restoring the verified snapshot if the schema is incompatible. Keep automatic deployment disabled.
