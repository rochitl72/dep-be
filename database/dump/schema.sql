-- DriveLegal Data Portal — Postgres schema (same DDL the app runs on first start; loading is optional).

CREATE TABLE IF NOT EXISTS users (
    id SERIAL PRIMARY KEY,
    username TEXT UNIQUE NOT NULL,
    full_name TEXT NOT NULL,
    email TEXT,
    password_hash TEXT NOT NULL,
    role TEXT NOT NULL CHECK(role IN ('contributor','approver','central_admin')),
    state_code TEXT,                 -- jurisdiction; NULL for central_admin
    district_code TEXT,              -- optional narrower jurisdiction
    designation TEXT,                -- e.g. "RTO, Chennai South"
    active INTEGER NOT NULL DEFAULT 1,
    created_at TEXT NOT NULL,
    last_login_at TEXT
);

CREATE TABLE IF NOT EXISTS audit_log (
    id SERIAL PRIMARY KEY,
    user_id INTEGER,
    username TEXT NOT NULL,
    action TEXT NOT NULL,            -- login, submit, approve, reject, create_entry, create_user, ...
    entity_type TEXT,                -- review_item | submission | user
    entity_id TEXT,
    detail_json TEXT,
    at TEXT NOT NULL
);

-- Seeded once from data/audit/review_queue.csv (the Task A audit's own
-- paper prototype of this exact workflow). The first 11 columns are the
-- audit's findings; the rest were deliberately left blank for a human
-- reviewer -- that blank is this table's workflow state.
CREATE TABLE IF NOT EXISTS review_items (
    id SERIAL PRIMARY KEY,
    priority INTEGER,
    impact_cells INTEGER,
    status TEXT,                     -- original audit verdict: contradicted / unverified / ...
    node_id TEXT,
    field TEXT,
    kind TEXT,
    subject TEXT,
    jurisdiction TEXT,
    state_code TEXT,                 -- derived from jurisdiction/node_id for filtering
    current_value TEXT,
    why_it_failed TEXT,
    where_to_look TEXT,
    -- workflow fields an official fills in:
    workflow_status TEXT NOT NULL DEFAULT 'open',  -- open | submitted | approved | rejected
    assigned_to INTEGER REFERENCES users(id)
);

-- Every correction AND every brand-new addition (a missed violation, a
-- missed fine row, a missed local alias/phrasing) goes through here as one
-- unified, sourced, reviewable unit of work.
CREATE TABLE IF NOT EXISTS submissions (
    id SERIAL PRIMARY KEY,
    review_item_id INTEGER REFERENCES review_items(id),  -- NULL for a fresh addition
    submission_type TEXT NOT NULL,   -- correction | new_violation | new_fine | new_alias | new_provision
    state_code TEXT,
    district_code TEXT,
    payload_json TEXT NOT NULL,      -- the actual field values being proposed
    statutory_ceiling_flag TEXT,     -- set by server-side guardrail check, not the submitter
    provenance_instrument TEXT,      -- e.g. "G.O. (2D) No. 14" / gazette notification
    provenance_date TEXT,            -- date of that instrument
    provenance_source_url TEXT,
    provenance_quote TEXT,           -- short verbatim quote from the source
    submitted_by INTEGER NOT NULL REFERENCES users(id),
    submitted_at TEXT NOT NULL,
    status TEXT NOT NULL DEFAULT 'pending',  -- pending | approved | rejected | changes_requested
    reviewed_by INTEGER REFERENCES users(id),
    reviewed_at TEXT,
    review_note TEXT
);

-- An approved submission is mirrored here in the exact shape of the main
-- app's backend/patch_engine.py `data_patches` table, so promoting it into
-- the live chatbot is a straight row copy, not new code.
CREATE TABLE IF NOT EXISTS approved_patches (
    id SERIAL PRIMARY KEY,
    submission_id INTEGER NOT NULL REFERENCES submissions(id),
    state_code TEXT,
    violation_code TEXT,
    vehicle_class TEXT,
    patch_type TEXT,
    old_fine_first TEXT,
    old_fine_repeat TEXT,
    new_fine_first TEXT,
    new_fine_repeat TEXT,
    imprisonment_days TEXT,
    effective_date TEXT,
    rule_summary TEXT,
    source_url TEXT,
    source_domain TEXT,
    approved_by INTEGER REFERENCES users(id),
    approved_at TEXT,
    patch_hash TEXT
);

CREATE INDEX IF NOT EXISTS idx_review_items_state ON review_items(state_code);
CREATE INDEX IF NOT EXISTS idx_review_items_status ON review_items(workflow_status);
CREATE INDEX IF NOT EXISTS idx_submissions_state ON submissions(state_code);
CREATE INDEX IF NOT EXISTS idx_submissions_status ON submissions(status);
