# Code Moderator backend

Python 3.13.13, FastAPI, Celery, Redis and PostgreSQL 17 with pgvector. The initial API defines only GET /api/v1/health/live and GET /api/v1/health/ready. The worker has no application jobs. No business tables, migrations, agents or external calls have been activated.

## Boundaries

- `app/main.py` assembles the API. Keep HTTP adapters in `app/api/v1`, response types in `app/schemas` and configuration in `app/core`.
- `app/workers/app.py` is the Celery entry point. Queue stable IDs and recheck authorization in application services.
- Introduce `app/modules/<domain>` for use cases and repositories, `app/db` and `alembic/versions` for persistence in Phase 1. Add parsers, AI adapters and sandbox code in their assigned phases.
- `docker/postgres` bootstraps the extension and non-superuser app role on an empty volume. The reference SQL under docs is never automatically executed.

## Later local setup

Use Docker Engine and Compose v2 or newer. Do everything for the backend in Docker. No host Python installation, virtual environment, host Redis or host database is needed. From this folder, when ready, copy `.env.example` to `.env` and fill in two distinct, random passwords. Keep the file private. PostgreSQL reads these initialization values only on first volume creation. Coordinate later password changes with database role rotation.

```sh
docker compose config --quiet
docker compose up --build -d
docker compose ps
docker compose logs -f api worker
docker compose down
```

The API binds to http://127.0.0.1:8000. Redis and PostgreSQL have no published ports. Named volumes survive a normal shutdown. Use a separate Compose project for integration fixtures. Do not mount a Docker socket. No host directory is provided for repository execution.

## Later quality checks

```sh
docker compose --profile test build test
docker compose --profile test run --rm test
docker compose --profile test run --rm test ruff check --no-cache app tests
docker compose --profile test run --rm test mypy --cache-dir=/tmp/mypy app
```

The isolated test target has no access to the data network. Rebuild after changes. Dependencies use uv.lock and install into the container's system Python. To update the lock deliberately after editing pyproject.toml, use a disposable Docker tool image with the project mounted, for example on Linux:

```sh
docker run --rm --user "$(id -u):$(id -g)" -e UV_CACHE_DIR=/tmp/uv -e UV_PYTHON_INSTALL_DIR=/tmp/python \
  -v "$PWD:/work" -w /work ghcr.io/astral-sh/uv:0.11.28-bookworm-slim \
  uv lock --python 3.13.13
```

## Design and delivery

- [Phase plan](docs/README.md) and [acceptance tests](docs/contracts/acceptance.md)
- [API](docs/contracts/api.md) and [Pydantic design models](docs/contracts/models.py)
- [Data lifecycle](docs/contracts/database.md) and [reference DDL](docs/contracts/schema.sql)
- [Agents](docs/contracts/agents.md), [retrieval](docs/contracts/retrieval.md) and [sandbox](docs/contracts/security.md)
- [Decisions, operating environments and recovery](docs/contracts/operations.md)

The initial Docker network isolates the worker from the internet. Weights, Groq and GitHub are deliberately unconfigured. Local analysis will use deterministic tools and local embeddings. A future external adapter requires an explicit opt-in and a separate network policy.
