-- DAVE file format, version 1 to version 2 (DRAFT).
-- Run as versioning.md describes: foreign keys off, inside one transaction.

-- The join rule starts at 0, which keeps what version 1 allowed, unless this
-- file was at version 2 before. The owner can change it afterwards.
ALTER TABLE dave_file RENAME TO dave_file_v1;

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

INSERT INTO dave_file
SELECT id, file_id, previous_file_id, format_status, title, agents_can_own, agents_can_decide,
  agents_can_resolve_flags,
  coalesce((SELECT payload ->> '$.anyone_can_join' FROM carryover
            WHERE from_version = 2 AND table_name = 'dave_file' AND row_id = '1'), 0),
  created_at
FROM dave_file_v1;

DROP TABLE dave_file_v1;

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

CREATE INDEX priority_by_holder ON priority (holder_id);
CREATE INDEX priority_by_statement ON priority (statement_id);
CREATE INDEX preference_by_holder ON preference (holder_id);

-- Restore what downgrade.sql kept, unless something it refers to is gone.
INSERT INTO priority (id, decision_id, holder_id, statement_id, other_decision_id, compromise_id,
  importance, created_by, created_at, updated_at)
SELECT payload ->> '$.id',
  payload ->> '$.decision_id',
  payload ->> '$.holder_id',
  payload ->> '$.statement_id',
  payload ->> '$.other_decision_id',
  payload ->> '$.compromise_id',
  payload ->> '$.importance',
  payload ->> '$.created_by',
  payload ->> '$.created_at',
  payload ->> '$.updated_at'
FROM carryover
WHERE from_version = 2 AND table_name = 'priority'
  AND EXISTS (SELECT 1 FROM decision WHERE id = payload ->> '$.decision_id')
  AND EXISTS (SELECT 1 FROM holder WHERE id = payload ->> '$.holder_id')
  AND EXISTS (SELECT 1 FROM dave_user WHERE id = payload ->> '$.created_by')
  AND (payload ->> '$.statement_id' IS NULL OR EXISTS (SELECT 1 FROM statement WHERE id = payload ->> '$.statement_id'))
  AND (payload ->> '$.other_decision_id' IS NULL OR EXISTS (SELECT 1 FROM decision WHERE id = payload ->> '$.other_decision_id'))
  AND (payload ->> '$.compromise_id' IS NULL OR EXISTS (SELECT 1 FROM compromise WHERE id = payload ->> '$.compromise_id'));

INSERT INTO preference (id, decision_id, holder_id, option_id, created_by, created_at, updated_at)
SELECT payload ->> '$.id',
  payload ->> '$.decision_id',
  payload ->> '$.holder_id',
  payload ->> '$.option_id',
  payload ->> '$.created_by',
  payload ->> '$.created_at',
  payload ->> '$.updated_at'
FROM carryover
WHERE from_version = 2 AND table_name = 'preference'
  AND EXISTS (SELECT 1 FROM decision WHERE id = payload ->> '$.decision_id')
  AND EXISTS (SELECT 1 FROM holder WHERE id = payload ->> '$.holder_id')
  AND EXISTS (SELECT 1 FROM dave_user WHERE id = payload ->> '$.created_by')
  AND EXISTS (SELECT 1 FROM decision_option
              WHERE id = payload ->> '$.option_id' AND decision_id = payload ->> '$.decision_id');

DELETE FROM carryover WHERE from_version = 2 AND (
  (table_name = 'dave_file' AND row_id = '1')
  OR (table_name = 'priority' AND row_id IN (SELECT id FROM priority))
  OR (table_name = 'preference' AND row_id IN (SELECT id FROM preference))
);

PRAGMA user_version = 2;
