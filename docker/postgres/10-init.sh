#!/bin/sh
set -eu
psql --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" --set=ON_ERROR_STOP=1 <<'SQL'
\getenv app_password APP_DB_PASSWORD
CREATE EXTENSION IF NOT EXISTS vector;
CREATE ROLE moderator LOGIN PASSWORD :'app_password';
CREATE SCHEMA moderator AUTHORIZATION moderator;
ALTER ROLE moderator SET search_path = moderator, public;
SQL
