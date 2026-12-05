#!/usr/bin/env bash
# Builds the iTracePH database from scratch and runs the tests.
# Usage: ./run_all.sh            (uses PGHOST, PGPORT, PGUSER from the environment)
set -euo pipefail
cd "$(dirname "$0")"
psql -q -v ON_ERROR_STOP=1 -f 01_create_database.sql
for f in 02_schema.sql 03_functions_triggers.sql 04_indexes.sql 05_views.sql 06_seed_reference.sql 07_seed_sample.sql; do
  echo "Running $f"
  psql -q -v ON_ERROR_STOP=1 -d itraceph -f "$f" > /dev/null
done
echo "Running 08_verification_tests.sql"
psql -q -v ON_ERROR_STOP=1 -d itraceph -f 08_verification_tests.sql
