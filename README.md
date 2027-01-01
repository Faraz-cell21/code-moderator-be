# Code Moderator backend

[Project overview](docs/overview.md) explains the main idea, planned workflow and tech stack.

Code Moderator helps developers explore legacy repositories and review proposed changes locally. This repository contains the FastAPI service and Celery worker for the [React workspace](https://github.com/Faraz-cell21/code-moderator-fe). Docker Compose runs Python 3.13.13, Redis and PostgreSQL 17 with pgvector.

The current API exposes liveness and readiness checks. The worker connects to Redis and responds to health checks. Repository import, analysis and supervised patch generation are [planned](docs/README.md). No AI provider or paid account is needed to run the stack.

## Boundaries

- `app/main.py` assembles the API. Keep HTTP adapters in `app/api/v1`, response types in `app/schemas` and configuration in `app/core`.
- `app/workers/app.py` is the Celery entry point. Queue stable IDs and recheck authorization in application services.
- Introduce `app/modules/<domain>` for use cases and repositories, `app/db` and `alembic/versions` for persistence in Phase 1. Add parsers, AI adapters and sandbox code in their assigned phases.
- `docker/postgres` bootstraps the extension and non-superuser app role on an empty volume. The reference SQL under docs is never automatically executed.

## Local development

Use Docker Engine with Compose support for `up --wait` and `watch --no-up`. Run commands from this directory. Make provides shortcuts. Python, packages, database services and quality tools run inside containers. No host Python installation or virtual environment is required.

```sh
make up
docker compose ps
curl -fsS http://127.0.0.1:8000/api/v1/health/ready
```

On first use, Make generates two passwords in a private, ignored `.env` using a disposable Docker container. Keep this file with your local setup. PostgreSQL reads these passwords only when initializing an empty volume. If the file is lost, restore the original credentials or rotate the database roles before restarting.

Without Make, copy `.env.example` to `.env`, fill in two distinct random passwords, then run `docker compose up --build --wait --wait-timeout 120`.

Startup waits for PostgreSQL, Redis, a Celery ping and API readiness. [Liveness](http://127.0.0.1:8000/api/v1/health/live) checks the API process. [Readiness](http://127.0.0.1:8000/api/v1/health/ready) checks a pgvector query with the application role and a Redis ping. [API docs](http://127.0.0.1:8000/docs) are available on loopback. Redis and PostgreSQL have no published ports.

- `make dev` starts the stack and watches `app/`, `pyproject.toml` and `uv.lock`. Compose rebuilds the API and worker on changes. Ctrl+C stops the watcher.
- `docker compose logs -f api worker` follows the application logs.
- `make down` stops the stack and keeps the database, Redis and artifact volumes.

Use a separate Compose project for integration fixtures. Keep the Docker socket and untrusted repository code outside application containers.

## Quality checks

Run `make fixtures` to build the pinned Python and TypeScript demo ZIPs in `storage/fixtures/`. This only packages sample data. The importer is planned for Phase 2.

`make test` rebuilds the isolated test image and runs pytest. `make check` also runs Ruff lint, formatting checks and mypy. The equivalent Docker commands are

```sh
docker compose run --build --rm test
docker compose run --rm test ruff check --no-cache app tests
docker compose run --rm test ruff format --check --no-cache app tests
docker compose run --rm test mypy --cache-dir=/tmp/mypy app
```

The isolated test target has no access to the data network. Rebuild after changes. Dependencies use uv.lock and install into the container's system Python. To update the lock deliberately after editing pyproject.toml, use a disposable Docker tool image with the project mounted, for example on Linux:

```sh
docker run --rm --user "$(id -u):$(id -g)" -e UV_CACHE_DIR=/tmp/uv -e UV_PYTHON_INSTALL_DIR=/tmp/python \
  -v "$PWD:/work" -w /work ghcr.io/astral-sh/uv:0.11.28-bookworm-slim \
  uv lock --python 3.13.13
```

## Design and delivery

- [Phase plan](docs/README.md) and [acceptance tests](docs/contracts/acceptance.md)
- [Phase 0 review](docs/phases/00.md) and [fixture inventory and requirement map](docs/contracts/fixtures.md)
- [API](docs/contracts/api.md) and [Pydantic design models](docs/contracts/models.py)
- [Data lifecycle](docs/contracts/database.md) and [reference DDL](docs/contracts/schema.sql)
- [Agents](docs/contracts/agents.md), [retrieval](docs/contracts/retrieval.md) and [sandbox](docs/contracts/security.md)
- [Decisions, operating environments and recovery](docs/contracts/operations.md)

The initial Docker network isolates the worker from the internet. Weights, Groq and GitHub are deliberately unconfigured. Local analysis will use deterministic tools and local embeddings. A future external adapter requires an explicit opt-in and a separate network policy.
