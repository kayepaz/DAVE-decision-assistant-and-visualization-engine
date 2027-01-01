-- DAVE file format, version 1 (DRAFT). Requires SQLite 3.37.0 or later.
-- Run on an empty database, then insert the single dave_file row.
-- Rules that SQL cannot express are in file-format.md.

PRAGMA application_id = 1145132613;  -- 0x44415645, "DAVE"
PRAGMA user_version = 1;

CREATE TABLE dave_file (
  id              INTEGER PRIMARY KEY CHECK (id = 1),
  format_status   TEXT NOT NULL CHECK (format_status IN ('draft', 'final')),
  title           TEXT NOT NULL,
  created_at      TEXT NOT NULL,
  created_by_tool TEXT NOT NULL,
  updated_at      TEXT NOT NULL,
  updated_by_tool TEXT NOT NULL
) STRICT;

CREATE TABLE situation (
  id           TEXT PRIMARY KEY NOT NULL,
  title        TEXT NOT NULL,
  description  TEXT NOT NULL DEFAULT '',
  in_scope     TEXT NOT NULL DEFAULT '',
  out_of_scope TEXT NOT NULL DEFAULT '',
  created_at   TEXT NOT NULL,
  updated_at   TEXT NOT NULL
) STRICT;

-- A person or discipline that can hold beliefs.
CREATE TABLE holder (
  id          TEXT PRIMARY KEY NOT NULL,
  kind        TEXT NOT NULL CHECK (kind IN ('person', 'discipline')),
  name        TEXT NOT NULL,
  description TEXT NOT NULL DEFAULT '',
  created_at  TEXT NOT NULL,
  updated_at  TEXT NOT NULL
) STRICT;

CREATE TABLE statement (
  id              TEXT PRIMARY KEY NOT NULL,
  situation_id    TEXT NOT NULL REFERENCES situation (id),
  body            TEXT NOT NULL,
  can_validate    TEXT NOT NULL DEFAULT 'unknown'
                  CHECK (can_validate IN ('yes', 'no', 'unknown')),
  validation_plan TEXT NOT NULL DEFAULT '',
  created_at      TEXT NOT NULL,
  updated_at      TEXT NOT NULL
) STRICT;

-- Two statements that cannot both be true. Stored once, smaller id first.
CREATE TABLE statement_conflict (
  id             TEXT PRIMARY KEY NOT NULL,
  statement_a_id TEXT NOT NULL REFERENCES statement (id),
  statement_b_id TEXT NOT NULL REFERENCES statement (id),
  note           TEXT NOT NULL DEFAULT '',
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
  created_at   TEXT NOT NULL
) STRICT;

CREATE TABLE belief (
  id                TEXT PRIMARY KEY NOT NULL,
  statement_id      TEXT NOT NULL REFERENCES statement (id),
  holder_id         TEXT NOT NULL REFERENCES holder (id),
  confidence        INTEGER CHECK (confidence BETWEEN 0 AND 100),
  would_change_mind TEXT NOT NULL DEFAULT '',
  withdrawn_at      TEXT,
  created_at        TEXT NOT NULL,
  updated_at        TEXT NOT NULL,
  UNIQUE (statement_id, holder_id)
) STRICT;

CREATE TABLE decision (
  id               TEXT PRIMARY KEY NOT NULL,
  situation_id     TEXT NOT NULL REFERENCES situation (id),
  parent_id        TEXT,
  title            TEXT NOT NULL,
  question         TEXT NOT NULL DEFAULT '',
  status           TEXT NOT NULL DEFAULT 'open'
                   CHECK (status IN ('open', 'decided', 'abandoned')),
  chosen_option_id TEXT,
  rationale        TEXT NOT NULL DEFAULT '',
  decided_by       TEXT REFERENCES holder (id),
  decided_at       TEXT,
  created_at       TEXT NOT NULL,
  updated_at       TEXT NOT NULL,
  UNIQUE (id, situation_id),
  CHECK (parent_id IS NULL OR parent_id <> id),
  CHECK ((status = 'decided') = (chosen_option_id IS NOT NULL)),
  CHECK ((status = 'decided') = (decided_at IS NOT NULL)),
  FOREIGN KEY (parent_id, situation_id)
    REFERENCES decision (id, situation_id) DEFERRABLE INITIALLY DEFERRED,
  FOREIGN KEY (chosen_option_id, id)
    REFERENCES decision_option (id, decision_id) DEFERRABLE INITIALLY DEFERRED
) STRICT;

CREATE TABLE decision_option (
  id          TEXT PRIMARY KEY NOT NULL,
  decision_id TEXT NOT NULL REFERENCES decision (id)
              DEFERRABLE INITIALLY DEFERRED,
  title       TEXT NOT NULL,
  description TEXT NOT NULL DEFAULT '',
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
  created_at         TEXT NOT NULL,
  updated_at         TEXT NOT NULL,
  CHECK ((belief_id IS NULL) <> (source_decision_id IS NULL)),
  CHECK (source_decision_id IS NULL OR source_decision_id <> decision_id),
  UNIQUE (decision_id, belief_id),
  UNIQUE (decision_id, source_decision_id)
) STRICT;

CREATE TABLE compromise (
  id          TEXT PRIMARY KEY NOT NULL,
  decision_id TEXT NOT NULL REFERENCES decision (id),
  given_up    TEXT NOT NULL,
  reason      TEXT NOT NULL,
  affects_id  TEXT REFERENCES holder (id),
  created_at  TEXT NOT NULL,
  updated_at  TEXT NOT NULL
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
  changed_by   TEXT REFERENCES holder (id),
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
  resolved_by     TEXT REFERENCES holder (id),
  resolved_at     TEXT,
  CHECK ((resolution IS NULL) = (resolved_at IS NULL)),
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

CREATE INDEX statement_by_situation ON statement (situation_id);
CREATE INDEX validation_by_statement ON validation (statement_id, seq);
CREATE INDEX belief_by_holder ON belief (holder_id);
CREATE INDEX decision_by_situation ON decision (situation_id);
CREATE INDEX decision_by_parent ON decision (parent_id);
CREATE INDEX option_by_decision ON decision_option (decision_id);
CREATE INDEX influence_by_belief ON influence (belief_id);
CREATE INDEX influence_by_source ON influence (source_decision_id);
CREATE INDEX compromise_by_decision ON compromise (decision_id);
CREATE INDEX flag_by_event ON review_flag (change_event_id);
