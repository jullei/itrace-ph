#!/usr/bin/env bash
# Rebuilds supabase/seed/demo_data.sql from Database/07_seed_sample.sql and
# backend/dev/add_submitted_reports.sql.
# Only the two blocks marked "-- =====" in demo_data.sql are replaced; the
# rest of that file (Supabase Auth users, kept passwords) is kept as it is.
# Personnel addresses are changed to @itraceph.gov.ph on the way in.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
python3 - "$here/../../Database/07_seed_sample.sql" "$here/demo_data.sql" <<'PY'
import sys
src, out = sys.argv[1], sys.argv[2]
body = open(src).read()
for line in ["\\set ON_ERROR_STOP on\n", "BEGIN;\n", "COMMIT;\n"]:
    body = body.replace(line, "", 1)
for a, b in {
    'admin.santos@example.com': 'm.santos@itraceph.gov.ph',
    'j.reyes@example.com': 'j.reyes@itraceph.gov.ph',
    'l.cruz@example.com': 'l.cruz@itraceph.gov.ph',
    'r.garcia@example.com': 'r.garcia@itraceph.gov.ph',
    't.mendoza@example.com': 't.mendoza@itraceph.gov.ph',
}.items():
    body = body.replace(a, b)
dev = open(src.replace("Database/07_seed_sample.sql", "backend/dev/add_submitted_reports.sql")).read()
dev = dev[dev.index("BEGIN;\n") + len("BEGIN;\n"):dev.index("COMMIT;\n")]
current = open(out).read()
start = current.index("-- ===== The team's sample data")
start = current.index("\n", start) + 1
end = current.index("\n-- ===== Two Submitted reports")
current = current[:start] + body + current[end:]
start = current.index("-- ===== Two Submitted reports")
start = current.index("\n", start) + 1
end = current.index("-- ===== end of add_submitted_reports.sql =====")
open(out, "w").write(current[:start] + dev + current[end:])
PY
echo "Rebuilt $here/demo_data.sql"
