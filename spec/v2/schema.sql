-- DAVE file format, version 2 (DRAFT). Requires SQLite 3.37.0 or later.
-- Run on an empty database, then add the first rows as ledger.md describes.
-- Rules that SQL cannot express are in file-format.md, users.md and ledger.md.

PRAGMA application_id = 1145132613;  -- 0x44415645, "DAVE"
PRAGMA user_version = 2;

-- The agents_can_* settings and anyone_can_join have no default: the creator must choose them.
CREATE TABLE dave_file (
  id                       INTEGER PRIMARY KEY CHECK (id = 1),
  file_id                  TEXT NOT NULL,
  previous_file_id         TEXT CHECK (previous_file_id <> file_id),
  format_status            TEXT NOT NULL CHECK (format_status IN ('draft', 'final')),
  title                    TEXT NOT NULL,
  agents_can_own           INTEGER NOT NULL CHECK (agents_can_own IN (0, 1)),
  agents_can_decide        INTEGER NOT NULL CHECK (agents_can_decide IN (0, 1)),
  agents_can_resolve_flags INTEGER NOT NULL CHECK (agents_can_resolve_flags IN (0, 1)),
  anyone_can_join          INTEGER NOT NULL CHECK (anyone_can_join IN (0, 1)),
  created_at               TEXT NOT NULL
) STRICT;

-- People and AI agents who take part in this file.
CREATE TABLE dave_user (
  id                  TEXT PRIMARY KEY NOT NULL,
  kind                TEXT NOT NULL CHECK (kind IN ('human', 'agent')),
  role                TEXT NOT NULL CHECK (role IN ('owner', 'contributor', 'viewer')),
  status              TEXT NOT NULL CHECK (status IN ('invited', 'active', 'inactive')),
  display_name        TEXT NOT NULL,
  is_pseudonym        INTEGER NOT NULL DEFAULT 0 CHECK (is_pseudonym IN (0, 1)),
  email               TEXT,
  responsible_user_id TEXT REFERENCES dave_user (id) DEFERRABLE INITIALLY DEFERRED,
  agent_model         TEXT,
  created_at          TEXT NOT NULL,
  updated_at          TEXT NOT NULL,
  CHECK ((kind = 'agent') = (responsible_user_id IS NOT NULL)),
  CHECK ((kind = 'agent') = (agent_model IS NOT NULL)),
  CHECK (role <> 'owner' OR status = 'active'),
  CHECK (is_pseudonym = 0 OR email IS NULL)
) STRICT;

CREATE UNIQUE INDEX one_owner ON dave_user (role) WHERE role = 'owner';

-- Optional link from a user to an account in another system. No secrets, ever.
CREATE TABLE identity_link (
  id          TEXT PRIMARY KEY NOT NULL,
  user_id     TEXT NOT NULL REFERENCES dave_user (id),
  method      TEXT NOT NULL,
  provider    TEXT NOT NULL,
  subject     TEXT NOT NULL,
  verified_at TEXT,
  created_at  TEXT NOT NULL,
  updated_at  TEXT NOT NULL,
  UNIQUE (user_id, method, provider, subject)
) STRICT;

-- Names a user had before. Deleted if the user asks for their name to be removed.
CREATE TABLE user_past_name (
  id           TEXT PRIMARY KEY NOT NULL,
  user_id      TEXT NOT NULL REFERENCES dave_user (id),
  display_name TEXT NOT NULL,
  replaced_at  TEXT NOT NULL
) STRICT;

-- Public keys only. Rows are deleted only when their user is removed.
CREATE TABLE user_key (
  id         TEXT PRIMARY KEY NOT NULL,
  user_id    TEXT NOT NULL REFERENCES dave_user (id),
  algorithm  TEXT NOT NULL CHECK (algorithm IN ('ed25519')),
  public_key TEXT NOT NULL UNIQUE,
  created_at TEXT NOT NULL,
  revoked_at TEXT
) STRICT;

CREATE TABLE owner_handover (
  id           TEXT PRIMARY KEY NOT NULL,
  from_user_id TEXT NOT NULL REFERENCES dave_user (id),
  to_user_id   TEXT NOT NULL REFERENCES dave_user (id),
  status       TEXT NOT NULL
               CHECK (status IN ('offered', 'accepted', 'declined', 'withdrawn')),
  offered_at   TEXT NOT NULL,
  closed_at    TEXT,
  CHECK (from_user_id <> to_user_id),
  CHECK ((status = 'offered') = (closed_at IS NULL))
) STRICT;

CREATE UNIQUE INDEX one_open_handover ON owner_handover (status) WHERE status = 'offered';

CREATE TABLE situation (
  id           TEXT PRIMARY KEY NOT NULL,
  title        TEXT NOT NULL,
  description  TEXT NOT NULL DEFAULT '',
  in_scope     TEXT NOT NULL DEFAULT '',
  out_of_scope TEXT NOT NULL DEFAULT '',
  created_by   TEXT NOT NULL REFERENCES dave_user (id),
  created_at   TEXT NOT NULL,
  updated_at   TEXT NOT NULL
) STRICT;

-- Anyone or anything that can hold beliefs: a user, a person who is not a
-- user, or a discipline. A user's name is kept only in dave_user.
CREATE TABLE holder (
  id          TEXT PRIMARY KEY NOT NULL,
  kind        TEXT NOT NULL CHECK (kind IN ('user', 'person', 'discipline')),
  user_id     TEXT UNIQUE REFERENCES dave_user (id),
  name        TEXT,
  description TEXT NOT NULL DEFAULT '',
  created_by  TEXT NOT NULL REFERENCES dave_user (id),
  created_at  TEXT NOT NULL,
  updated_at  TEXT NOT NULL,
  CHECK ((kind = 'user') = (user_id IS NOT NULL)),
  CHECK ((kind = 'user') = (name IS NULL))
) STRICT;

-- holder_id must be a holder of kind 'discipline'.
CREATE TABLE user_discipline (
  id         TEXT PRIMARY KEY NOT NULL,
  user_id    TEXT NOT NULL REFERENCES dave_user (id),
  holder_id  TEXT NOT NULL REFERENCES holder (id),
  created_at TEXT NOT NULL,
  UNIQUE (user_id, holder_id)
) STRICT;

CREATE TABLE statement (
  id              TEXT PRIMARY KEY NOT NULL,
  situation_id    TEXT NOT NULL REFERENCES situation (id),
  body            TEXT NOT NULL,
  can_validate    TEXT NOT NULL DEFAULT 'unknown'
                  CHECK (can_validate IN ('yes', 'no', 'unknown')),
  validation_plan TEXT NOT NULL DEFAULT '',
  created_by      TEXT NOT NULL REFERENCES dave_user (id),
  created_at      TEXT NOT NULL,
  updated_at      TEXT NOT NULL
) STRICT;

-- Two statements that cannot both be true. Stored once, smaller id first.
CREATE TABLE statement_conflict (
  id             TEXT PRIMARY KEY NOT NULL,
  statement_a_id TEXT NOT NULL REFERENCES statement (id),
  statement_b_id TEXT NOT NULL REFERENCES statement (id),
  note           TEXT NOT NULL DEFAULT '',
  created_by     TEXT NOT NULL REFERENCES dave_user (id),
  created_at     TEXT NOT NULL,
  updated_at     TEXT NOT NULL,
  CHECK (statement_a_id < statement_b_id),
  UNIQUE (statement_a_id, statement_b_id)
) STRICT;

-- Append-only. seq orders validations; the highest seq is the latest.
CREATE TABLE validation (
  seq          INTEGER PRIMARY KEY AUTOINCREMENT,
  id           TEXT NOT NULL UNIQUE,
  statement_id TEXT NOT NULL REFERENCES statement (id),
  outcome      TEXT NOT NULL
               CHECK (outcome IN ('confirmed', 'refuted', 'inconclusive')),
  method       TEXT NOT NULL,
  evidence     TEXT NOT NULL DEFAULT '',
  validated_by TEXT REFERENCES holder (id),
  validated_at TEXT NOT NULL,
  created_by   TEXT NOT NULL REFERENCES dave_user (id),
  created_at   TEXT NOT NULL
) STRICT;

CREATE TABLE belief (
  id                TEXT PRIMARY KEY NOT NULL,
  statement_id      TEXT NOT NULL REFERENCES statement (id),
  holder_id         TEXT NOT NULL REFERENCES holder (id),
  confidence        INTEGER CHECK (confidence BETWEEN 0 AND 100),
  would_change_mind TEXT NOT NULL DEFAULT '',
  withdrawn_at      TEXT,
  created_by        TEXT NOT NULL REFERENCES dave_user (id),
  created_at        TEXT NOT NULL,
  updated_at        TEXT NOT NULL,
  UNIQUE (statement_id, holder_id, created_by)
) STRICT;

CREATE TABLE decision (
  id               TEXT PRIMARY KEY NOT NULL,
  situation_id     TEXT NOT NULL REFERENCES situation (id),
  parent_id        TEXT,
  replaces_id      TEXT REFERENCES decision (id) DEFERRABLE INITIALLY DEFERRED,
  title            TEXT NOT NULL,
  question         TEXT NOT NULL DEFAULT '',
  status           TEXT NOT NULL DEFAULT 'open'
                   CHECK (status IN ('open', 'decided', 'abandoned')),
  chosen_option_id TEXT,
  rationale        TEXT NOT NULL DEFAULT '',
  decided_at       TEXT,
  created_by       TEXT NOT NULL REFERENCES dave_user (id),
  created_at       TEXT NOT NULL,
  updated_at       TEXT NOT NULL,
  UNIQUE (id, situation_id),
  CHECK (parent_id IS NULL OR parent_id <> id),
  CHECK (replaces_id IS NULL OR replaces_id <> id),
  CHECK ((status = 'decided') = (chosen_option_id IS NOT NULL)),
  CHECK ((status = 'decided') = (decided_at IS NOT NULL)),
  FOREIGN KEY (parent_id, situation_id)
    REFERENCES decision (id, situation_id) DEFERRABLE INITIALLY DEFERRED,
  FOREIGN KEY (chosen_option_id, id)
    REFERENCES decision_option (id, decision_id) DEFERRABLE INITIALLY DEFERRED
) STRICT;

CREATE UNIQUE INDEX one_replacement ON decision (replaces_id) WHERE status <> 'abandoned';

CREATE TABLE decision_option (
  id          TEXT PRIMARY KEY NOT NULL,
  decision_id TEXT NOT NULL REFERENCES decision (id)
              DEFERRABLE INITIALLY DEFERRED,
  title       TEXT NOT NULL,
  description TEXT NOT NULL DEFAULT '',
  created_by  TEXT NOT NULL REFERENCES dave_user (id),
  created_at  TEXT NOT NULL,
  updated_at  TEXT NOT NULL,
  UNIQUE (id, decision_id)
) STRICT;

-- The source is exactly one of: a belief, or another decision.
CREATE TABLE influence (
  id                 TEXT PRIMARY KEY NOT NULL,
  decision_id        TEXT NOT NULL REFERENCES decision (id),
  belief_id          TEXT REFERENCES belief (id),
  source_decision_id TEXT REFERENCES decision (id),
  is_key             INTEGER NOT NULL DEFAULT 1 CHECK (is_key IN (0, 1)),
  effect             TEXT NOT NULL DEFAULT '',
  created_by         TEXT NOT NULL REFERENCES dave_user (id),
  created_at         TEXT NOT NULL,
  updated_at         TEXT NOT NULL,
  CHECK ((belief_id IS NULL) <> (source_decision_id IS NULL)),
  CHECK (source_decision_id IS NULL OR source_decision_id <> decision_id),
  UNIQUE (decision_id, belief_id, created_by),
  UNIQUE (decision_id, source_decision_id, created_by)
) STRICT;

CREATE TABLE compromise (
  id          TEXT PRIMARY KEY NOT NULL,
  decision_id TEXT NOT NULL REFERENCES decision (id),
  given_up    TEXT NOT NULL,
  reason      TEXT NOT NULL,
  affects_id  TEXT REFERENCES holder (id),
  created_by  TEXT NOT NULL REFERENCES dave_user (id),
  created_at  TEXT NOT NULL,
  updated_at  TEXT NOT NULL
) STRICT;

-- How much something matters to a holder when they consider a decision.
-- The subject is exactly one of: a statement, another decision, or a compromise.
CREATE TABLE priority (
  id                TEXT PRIMARY KEY NOT NULL,
  decision_id       TEXT NOT NULL REFERENCES decision (id),
  holder_id         TEXT NOT NULL REFERENCES holder (id),
  statement_id      TEXT REFERENCES statement (id),
  other_decision_id TEXT REFERENCES decision (id),
  compromise_id     TEXT REFERENCES compromise (id),
  importance        INTEGER NOT NULL CHECK (importance BETWEEN 0 AND 3),
  created_by        TEXT NOT NULL REFERENCES dave_user (id),
  created_at        TEXT NOT NULL,
  updated_at        TEXT NOT NULL,
  CHECK ((statement_id IS NOT NULL) + (other_decision_id IS NOT NULL) + (compromise_id IS NOT NULL) = 1),
  CHECK (other_decision_id IS NULL OR other_decision_id <> decision_id),
  UNIQUE (decision_id, statement_id, holder_id, created_by),
  UNIQUE (decision_id, other_decision_id, holder_id, created_by),
  UNIQUE (decision_id, compromise_id, holder_id, created_by)
) STRICT;

-- The option a holder would choose, whatever was decided.
CREATE TABLE preference (
  id          TEXT PRIMARY KEY NOT NULL,
  decision_id TEXT NOT NULL REFERENCES decision (id),
  holder_id   TEXT NOT NULL REFERENCES holder (id),
  option_id   TEXT NOT NULL,
  created_by  TEXT NOT NULL REFERENCES dave_user (id),
  created_at  TEXT NOT NULL,
  updated_at  TEXT NOT NULL,
  UNIQUE (decision_id, holder_id, created_by),
  FOREIGN KEY (option_id, decision_id) REFERENCES decision_option (id, decision_id)
) STRICT;

-- A comment on any content row, including another comment.
CREATE TABLE comment (
  id            TEXT PRIMARY KEY NOT NULL,
  subject_table TEXT NOT NULL CHECK (subject_table IN (
                  'situation', 'holder', 'statement', 'statement_conflict',
                  'validation', 'belief', 'decision', 'decision_option',
                  'influence', 'compromise', 'review_flag', 'comment')),
  subject_id    TEXT NOT NULL,
  body          TEXT NOT NULL,
  created_by    TEXT NOT NULL REFERENCES dave_user (id),
  created_at    TEXT NOT NULL,
  updated_at    TEXT NOT NULL
) STRICT;

-- Append-only history of the changes that raise review flags.
-- subject_id is not a foreign key, so history outlives its subject.
CREATE TABLE change_event (
  seq          INTEGER PRIMARY KEY AUTOINCREMENT,
  id           TEXT NOT NULL UNIQUE,
  subject_type TEXT NOT NULL
               CHECK (subject_type IN ('statement', 'belief', 'decision')),
  subject_id   TEXT NOT NULL,
  change_type  TEXT NOT NULL CHECK (change_type IN (
                 'statement_edited', 'validation_changed',
                 'confidence_changed', 'belief_withdrawn', 'belief_restored',
                 'choice_changed', 'status_changed')),
  old_value    TEXT,
  new_value    TEXT,
  reason       TEXT NOT NULL DEFAULT '',
  changed_by   TEXT NOT NULL REFERENCES dave_user (id),
  changed_at   TEXT NOT NULL
) STRICT;

CREATE TABLE review_flag (
  id              TEXT PRIMARY KEY NOT NULL,
  decision_id     TEXT NOT NULL REFERENCES decision (id),
  change_event_id TEXT NOT NULL REFERENCES change_event (id),
  is_direct       INTEGER NOT NULL CHECK (is_direct IN (0, 1)),
  raised_at       TEXT NOT NULL,
  resolution      TEXT CHECK (resolution IN ('still_holds', 'decision_changed')),
  resolution_note TEXT NOT NULL DEFAULT '',
  resolved_by     TEXT REFERENCES dave_user (id),
  resolved_at     TEXT,
  CHECK ((resolution IS NULL) = (resolved_at IS NULL)),
  CHECK ((resolution IS NULL) = (resolved_by IS NULL)),
  UNIQUE (decision_id, change_event_id)
) STRICT;

-- Data held for other format versions. See versioning.md.
CREATE TABLE carryover (
  from_version INTEGER NOT NULL,
  table_name   TEXT NOT NULL,
  row_id       TEXT NOT NULL,
  payload      TEXT NOT NULL CHECK (json_valid(payload)),
  PRIMARY KEY (from_version, table_name, row_id)
) STRICT;

-- Append-only record of every change. See ledger.md. user_id and key_id are not
-- foreign keys, so the record outlives a user who is removed.
CREATE TABLE ledger_entry (
  seq         INTEGER PRIMARY KEY CHECK (seq >= 1),
  user_id     TEXT NOT NULL,
  recorded_at TEXT NOT NULL,
  tool        TEXT NOT NULL,
  action      TEXT NOT NULL CHECK (action IN ('insert', 'update', 'delete')),
  table_name  TEXT NOT NULL,
  row_id      TEXT NOT NULL,
  row_hash    TEXT,
  event       TEXT NOT NULL DEFAULT '',
  details     TEXT NOT NULL DEFAULT '{}' CHECK (json_valid(details)),
  prev_hash   TEXT NOT NULL,
  entry_hash  TEXT NOT NULL UNIQUE,
  key_id      TEXT,
  signature   TEXT,
  CHECK ((action = 'delete') = (row_hash IS NULL)),
  CHECK ((key_id IS NULL) = (signature IS NULL))
) STRICT;

-- The secret salt for each current row's hash, and its latest ledger entry.
CREATE TABLE row_seal (
  table_name TEXT NOT NULL,
  row_id     TEXT NOT NULL,
  salt       TEXT NOT NULL,
  seq        INTEGER NOT NULL REFERENCES ledger_entry (seq),
  PRIMARY KEY (table_name, row_id)
) STRICT;

CREATE INDEX statement_by_situation ON statement (situation_id);
CREATE INDEX validation_by_statement ON validation (statement_id, seq);
CREATE INDEX belief_by_holder ON belief (holder_id);
CREATE INDEX decision_by_situation ON decision (situation_id);
CREATE INDEX decision_by_parent ON decision (parent_id);
CREATE INDEX option_by_decision ON decision_option (decision_id);
CREATE INDEX influence_by_belief ON influence (belief_id);
CREATE INDEX influence_by_source ON influence (source_decision_id);
CREATE INDEX compromise_by_decision ON compromise (decision_id);
CREATE INDEX priority_by_holder ON priority (holder_id);
CREATE INDEX priority_by_statement ON priority (statement_id);
CREATE INDEX preference_by_holder ON preference (holder_id);
CREATE INDEX comment_by_subject ON comment (subject_table, subject_id);
CREATE INDEX ledger_by_row ON ledger_entry (table_name, row_id, seq);
CREATE INDEX flag_by_event ON review_flag (change_event_id);
