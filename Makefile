.PHONY: up dev down test check fixtures

up: .env
	docker compose up --build --wait --wait-timeout 120

dev: up
	docker compose watch --no-up

down:
	docker compose down

test: .env
	docker compose run --build --rm test

check: test
	docker compose run --rm test ruff check --no-cache app tests
	docker compose run --rm test ruff format --check --no-cache app tests
	docker compose run --rm test mypy --cache-dir=/tmp/mypy app

# Only bootstrap a new checkout. PostgreSQL keeps its original passwords on disk.
.env:
	@set -euC; umask 077; \
	credentials=$$(docker run --rm --network none python:3.13.13-slim-bookworm \
		python -c 'import secrets; print("POSTGRES_PASSWORD=" + secrets.token_hex(32)); print("APP_DB_PASSWORD=" + secrets.token_hex(32))'); \
	printf '%s\n' "$$credentials" > .env

fixtures: .env
	mkdir -p storage/fixtures
	docker compose run --build --rm --user "$$(id -u):$$(id -g)" \
		--volume "$$PWD/storage/fixtures:/out" test python tests/fixtures/archives.py
