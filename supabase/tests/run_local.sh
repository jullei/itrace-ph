#!/usr/bin/env bash
# Builds a throw-away database with the local Supabase stand-in, applies the
# migrations in order and runs the tests. Needs a local PostgreSQL 16 server.
# Usage: ./run_local.sh   (as a user that can run psql as postgres)
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
db=itraceph_supabase_test
psql_admin() { psql -X -v ON_ERROR_STOP=1 -U postgres "$@"; }
psql_admin -q -c "DROP DATABASE IF EXISTS $db" -c "CREATE DATABASE $db"
for role in anon authenticated service_role; do
  psql_admin -q -c "DO \$\$BEGIN IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = '$role') THEN EXECUTE 'DROP OWNED BY $role'; END IF; END\$\$" -d $db >/dev/null 2>&1 || true
done
psql_admin -q -d $db -c "DROP ROLE IF EXISTS anon; DROP ROLE IF EXISTS authenticated; DROP ROLE IF EXISTS service_role;" >/dev/null 2>&1 || true
psql_admin -q -d $db -f "$here/00_local_supabase_stub.sql"
for f in "$here"/../migrations/*.sql; do
  echo "Applying $(basename "$f")"
  psql_admin -q -d $db -f "$f" >/dev/null
done
for t in "$here"/[1-9]*_test.sql; do
  echo "Running $(basename "$t")"
  psql_admin -q -d $db -f "$t"
done
