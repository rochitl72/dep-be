# dep-be — DriveLegal Data Entry Portal backend (FastAPI + Python + Postgres)

Frontend: **dep-fe**. Named-official JWT auth (contributor / approver / central_admin), second-official approval, audit log.
It never writes to the audited law graph: `reference/drivelegal_source.db` is a read-only mirror; approved changes land as `approved_patches` rows.

## Run
    python3 -m venv .venv && . .venv/bin/activate && pip install -r requirements.txt
    cp .env.example .env     # or use config/db.config.local
    uvicorn app.main:app --host 0.0.0.0 --port 8004
Storage: **SQLite file `data/portal.db` when `DATABASE_URL` is unset** (local demo); **Postgres when `DATABASE_URL=postgresql://...`** (deployment).
Tables are created and seeded (review queue + demo accounts, password `ChangeMe123!`) on first start — **change or delete the demo accounts before any real use**.

## Database config
`config/db.config` (committed, current server space, no password) ← overlaid by `config/db.config.local` (git-ignored) ← overlaid by env vars.
**Server team:** `cp config/db.config.production.example config/db.config.local`, fill the `CHANGE_ME` values (DB URL, JWT secret, allowed origin), run `database/load.sh`.
Dump: `database/dump/schema.sql` (committed); refresh with `DB_URL=... [WITH_DATA=1] bash database/dump.sh`.

## CI
`.github/workflows/ci.yml` compiles and tests on every push. Deployment is handled by the server team.
