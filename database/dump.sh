#!/usr/bin/env bash
# Write a fresh Postgres dump into database/dump/ .   DB_URL=postgresql://user:pass@host:port/db bash database/dump.sh
# (schema.sql = tables only, safe to commit.  data.sql = rows; contains user/chat data - do NOT commit real data.)
set -e; cd "$(dirname "$0")"
: "${DB_URL:?set DB_URL=postgresql://user:password@host:port/dbname}"
pg_dump --schema-only --no-owner --no-privileges "$DB_URL" > dump/schema.sql
if [ "${WITH_DATA:-0}" = 1 ]; then pg_dump --data-only --no-owner --no-privileges "$DB_URL" > dump/data.sql; echo "wrote schema.sql + data.sql"; else echo "wrote schema.sql (set WITH_DATA=1 to include rows)"; fi
