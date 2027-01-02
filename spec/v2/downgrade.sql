-- DAVE file format, version 2 to version 1 (DRAFT).
-- Run as versioning.md describes: foreign keys off, inside one transaction.
-- Version 1 has no place for priorities, preferences or the join rule, so they
-- are kept in carryover. Users who joined by themselves stay users.

INSERT INTO carryover (from_version, table_name, row_id, payload)
SELECT 2, 'dave_file', '1', json_object('anyone_can_join', anyone_can_join) FROM dave_file;

INSERT INTO carryover (from_version, table_name, row_id, payload)
SELECT 2, 'priority', id, json_object(
  'id', id,
  'decision_id', decision_id,
  'holder_id', holder_id,
  'statement_id', statement_id,
  'other_decision_id', other_decision_id,
  'compromise_id', compromise_id,
  'importance', importance,
  'created_by', created_by,
  'created_at', created_at,
  'updated_at', updated_at)
FROM priority;

INSERT INTO carryover (from_version, table_name, row_id, payload)
SELECT 2, 'preference', id, json_object(
  'id', id,
  'decision_id', decision_id,
  'holder_id', holder_id,
  'option_id', option_id,
  'created_by', created_by,
  'created_at', created_at,
  'updated_at', updated_at)
FROM preference;

DROP TABLE priority;
DROP TABLE preference;

ALTER TABLE dave_file RENAME TO dave_file_v2;

CREATE TABLE dave_file (
  id                       INTEGER PRIMARY KEY CHECK (id = 1),
  file_id                  TEXT NOT NULL,
  previous_file_id         TEXT CHECK (previous_file_id <> file_id),
  format_status            TEXT NOT NULL CHECK (format_status IN ('draft', 'final')),
  title                    TEXT NOT NULL,
  agents_can_own           INTEGER NOT NULL CHECK (agents_can_own IN (0, 1)),
  agents_can_decide        INTEGER NOT NULL CHECK (agents_can_decide IN (0, 1)),
  agents_can_resolve_flags INTEGER NOT NULL CHECK (agents_can_resolve_flags IN (0, 1)),
  created_at               TEXT NOT NULL
) STRICT;

INSERT INTO dave_file
SELECT id, file_id, previous_file_id, format_status, title, agents_can_own, agents_can_decide,
  agents_can_resolve_flags, created_at
FROM dave_file_v2;

DROP TABLE dave_file_v2;

PRAGMA user_version = 1;
