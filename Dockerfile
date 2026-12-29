FROM ghcr.io/astral-sh/uv:0.11.28 AS uv
FROM python:3.13.13-slim-bookworm AS base
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1
WORKDIR /srv
RUN groupadd --gid 10001 moderator && useradd --uid 10001 --gid moderator --create-home moderator \
    && install -d -o moderator -g moderator /data/artifacts
COPY pyproject.toml uv.lock ./
FROM base AS dependencies
COPY --from=uv /uv /usr/bin/uv
RUN uv export --locked --no-dev --no-emit-project -o /tmp/requirements.txt \
    && uv pip install --system --require-hashes --only-binary :all: -r /tmp/requirements.txt

FROM dependencies AS test
RUN uv export --locked --group dev --no-emit-project -o /tmp/dev.txt \
    && uv pip install --system --require-hashes --only-binary :all: -r /tmp/dev.txt
COPY app app
COPY tests tests
USER moderator
CMD ["python", "-m", "pytest", "-p", "no:cacheprovider"]

FROM base AS runtime
COPY --from=dependencies /usr/local/ /usr/local/
COPY app app
USER moderator
CMD ["python", "-m", "uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
