#!/usr/bin/env bash
# Create role + database on a Postgres server and load the dump.
#   bash database/load.sh <admin_url> <db_password>      e.g.  bash database/load.sh postgresql://postgres@127.0.0.1:5432/postgres 'S3cret'
# Prints the DATABASE URL line to paste into config/db.config.local
set -e; cd "$(dirname "$0")"
ADMIN="${1:?admin url}"; PW="${2:?password for data_audit_user}"; DB="${DB_NAME:-data_audit_portal}"; US="${DB_USER:-data_audit_user}"
psql "$ADMIN" -v ON_ERROR_STOP=1 -c "DO \$\$ BEGIN IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname='$US') THEN CREATE ROLE $US LOGIN PASSWORD '$PW'; END IF; END \$\$;"
psql "$ADMIN" -tc "SELECT 1 FROM pg_database WHERE datname='$DB'" | grep -q 1 || psql "$ADMIN" -c "CREATE DATABASE $DB OWNER $US"
DBURL="$(python3 - "$ADMIN" "$DB" <<'PY'
import sys,urllib.parse as u
p=u.urlparse(sys.argv[1]); print(p._replace(path='/'+sys.argv[2]).geturl())
PY
)"
psql "$DBURL" -v ON_ERROR_STOP=1 -f dump/schema.sql
[ -s dump/data.sql ] && psql "$DBURL" -v ON_ERROR_STOP=1 -f dump/data.sql || true
psql "$DBURL" -c "GRANT ALL ON ALL TABLES IN SCHEMA public TO $US; GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO $US;"
ENC=$(python3 -c "import urllib.parse,sys;print(urllib.parse.quote(sys.argv[1],safe=''))" "$PW")
echo "Done. Put this in config/db.config.local:"; echo "  DATABASE_LINE=postgresql://$US:$ENC@<db-host>:5432/$DB"
