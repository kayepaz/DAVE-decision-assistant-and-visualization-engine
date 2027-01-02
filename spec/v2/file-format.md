# DAVE file format, version 2

Status: **draft**. Structure is defined by [schema.sql](schema.sql). This document, [users.md](users.md) and [ledger.md](ledger.md) add the rules SQL cannot express. Terms are defined in [definitions.md](../../docs/definitions.md).

Version 2 adds priorities, preferences and the join rule to version 1. Nothing else changed. [upgrade.sql](upgrade.sql) and [downgrade.sql](downgrade.sql) convert between them.

## Container

- A DAVE file is one SQLite 3 database. Writers need SQLite 3.37.0 or later, for `STRICT` tables.
- The extension is `.DAVE`. Tools MUST write it in capitals and accept any case.
- `application_id` is `1145132613` and `user_version` is `2`.
- Text encoding is UTF-8. The database MUST NOT be encrypted.
- Set `PRAGMA foreign_keys = ON` on every connection.
- A closed file MUST be complete by itself. Tools using WAL mode MUST checkpoint and return to `journal_mode = DELETE` before closing.
- Tools MUST NOT add tables, columns, indexes, triggers or views. Tool settings belong outside the file.
- Treat all content as untrusted. Never execute stored text, and escape it for display.

## Values

- `id` columns are lowercase UUIDs with hyphens (RFC 9562), except `dave_file.id`, which is `1`. Never reuse an id.
- `*_at` columns are UTC in the form `YYYY-MM-DDTHH:MM:SSZ`.
- `created_at` never changes. `updated_at` changes with any edit to its row.
- Text is plain text. An empty string means "not given".
- `confidence` is how sure the holder is that the statement is true, from 0 to 100. 100 is certain that it is true, 50 could go either way, and 0 is certain that it is not. NULL means "not stated", which is not 0.
- `importance` is 0 (does not matter at all), 1 (matters a little), 2 (matters quite a bit) or 3 (matters a lot). For "not stated", leave the row out.
- `dave_file` has exactly one row. `file_id` is the permanent id of this file. `previous_file_id` is set only in a [successor file](users.md#when-the-owner-is-gone).
- `created_by` is the user who entered the row. It never changes.

## Tables

| Table | Holds | Term |
| --- | --- | --- |
| `dave_file` | Facts about the file, its rules for AI agents, and whether anyone can join | |
| `dave_user` | Everyone who takes part; see [users.md](users.md) | User |
| `user_past_name`, `identity_link`, `user_key`, `user_discipline` | A user's past names, outside accounts, public keys and disciplines | |
| `owner_handover` | Offers to hand over ownership | Owner |
| `situation` | Scope; a file can have several | Situation |
| `holder` | Whoever holds a belief: a user, a person who is not a user, or a discipline | Discipline |
| `statement` | Claims, and whether and how they can be validated | Statement |
| `statement_conflict` | Pairs of statements that cannot both be true | |
| `validation` | Every check of a statement | Validation |
| `belief` | One holder's belief in one statement | Belief |
| `decision` | Decisions; `parent_id` is the larger decision this is part of, and `replaces_id` the one it [replaces](users.md#replacing-a-decision) | Decision |
| `decision_option` | The options for each decision | |
| `influence` | What affected a decision, and how | Influence |
| `compromise` | What was given up, why, and optionally who it affects | Compromise |
| `priority` | How much a statement, another decision or a compromise matters to one holder in a decision | Priority |
| `preference` | The option one holder would choose in a decision | Point of view |
| `comment` | Remarks about other rows | Comment |
| `change_event` | History of triggering changes | |
| `review_flag` | Decisions needing another look | Review flag |
| `ledger_entry`, `row_seal` | The record of every change, used to reveal tampering; see [ledger.md](ledger.md) | Ledger |
| `carryover` | Data kept for other versions; see [versioning.md](../versioning.md) | |

## Rules beyond the schema

- Following `parent_id` MUST NOT lead back to the starting decision.
- Influences MAY form loops and MAY cross situations.
- `validation` and `change_event` are append-only. To correct one, add another. The only exception is [redaction](users.md#removing-a-name) by the user who entered it.
- Every change MUST be recorded in the ledger, in the same transaction.
- Only change what [users.md](users.md#who-can-change-what) allows.
- Withdraw a belief by setting `withdrawn_at`. Do not delete a belief that an influence uses.
- A priority or preference never changes a decision, and adding, changing or deleting one is not a triggering change.
- To delete a decision, first delete its options, influences, compromises, priorities and preferences, and delete or move its smaller decisions. If you are not allowed to change one of those rows, abandon the decision instead.
- Never delete a review flag. A decision that has had one, open or cleared, can be abandoned but not deleted.

## Derived values

Derive these when reading. Do not store them.

A statement's **validation state** is the outcome of its latest `validation` row that is `confirmed` or `refuted`. An `inconclusive` result does not change the state. With no such row, the state is `unvalidated`.

An active belief (`withdrawn_at` is NULL) is:

- a **fact** if its statement is `confirmed`;
- **refuted** if its statement is `refuted`;
- an **assumption** if its statement is `unvalidated` and a decision that is not abandoned has it as an influence;
- otherwise only a **belief**.

A **point of view** is a situation plus one `holder`. It contains the active beliefs of that holder whose statements belong to the situation, and that holder's priorities and preferences for its decisions. A user's or person's point of view does not include the beliefs of their discipline, or the reverse. Whether a holder agrees with a statement is the `confidence` of their own belief in it. If several users recorded beliefs, priorities or preferences for the same holder and subject, show them all, with who entered each.

## Flagging changes

### Triggering changes

| Change | `change_type` | `subject_type` | `old_value`, `new_value` |
| --- | --- | --- | --- |
| Statement `body` edited | `statement_edited` | `statement` | The text |
| Validation state changed | `validation_changed` | `statement` | The states |
| Belief `confidence` changed | `confidence_changed` | `belief` | The numbers, as text |
| Belief withdrawn | `belief_withdrawn` | `belief` | NULL |
| Belief restored | `belief_restored` | `belief` | NULL |
| Decision's chosen option changed while it stays decided | `choice_changed` | `decision` | The option ids |
| Decision `status` changed, or a replacement added that is already decided | `status_changed` | `decision` | The statuses; `open` is the old one for an added replacement |

Correcting a statement's spelling still counts as an edit, because a tool cannot tell whether the meaning changed.

### Which decisions are flagged

1. Start with the decisions **directly** affected:
   - For a statement: every decision influenced by any belief in it.
   - For a belief: every decision influenced by it.
   - For a decision: its parent, its smaller decisions, and every decision it influences. Include the same for every decision it replaces, directly or through other replacements.
2. From each affected decision, add its parent, every decision it influences, and the decision it replaces. Repeat until nothing new is found.
3. Remove abandoned decisions, decisions that have been replaced, and the decision that is itself the subject of the change. Continue *through* them in step 2.

Smaller decisions are included only in step 1, when a decision itself changes. A flag alone does not travel down the tree, because the larger decision has not changed yet.

The rows this creates are attributed to the user who made the change. In one transaction, a tool MUST save the change, insert one `change_event`, and insert one `review_flag` for each affected decision. `is_direct` is 1 for decisions found in step 1.

This query returns the result for the event `:event_id`:

```sql
WITH RECURSIVE
ev AS (
  SELECT subject_type AS t, subject_id AS s
  FROM change_event WHERE id = :event_id
),
subject (id) AS (
  SELECT s FROM ev WHERE t = 'decision'
  UNION
  SELECT d.replaces_id FROM subject JOIN decision d ON d.id = subject.id
    WHERE d.replaces_id IS NOT NULL
),
direct (id) AS (
  SELECT i.decision_id FROM ev
    JOIN belief b ON (ev.t = 'statement' AND b.statement_id = ev.s)
                  OR (ev.t = 'belief' AND b.id = ev.s)
    JOIN influence i ON i.belief_id = b.id
  UNION
  SELECT d.parent_id FROM subject s JOIN decision d ON d.id = s.id
    WHERE d.parent_id IS NOT NULL
  UNION
  SELECT d.id FROM subject s JOIN decision d ON d.parent_id = s.id
  UNION
  SELECT i.decision_id FROM subject s JOIN influence i ON i.source_decision_id = s.id
),
affected (id) AS (
  SELECT id FROM direct
  UNION
  SELECT n.to_id FROM affected a JOIN (
    SELECT id AS from_id, parent_id AS to_id
      FROM decision WHERE parent_id IS NOT NULL
    UNION ALL
    SELECT source_decision_id, decision_id
      FROM influence WHERE source_decision_id IS NOT NULL
    UNION ALL
    SELECT id, replaces_id
      FROM decision WHERE replaces_id IS NOT NULL
  ) n ON n.from_id = a.id
)
SELECT d.id AS decision_id, d.id IN (SELECT id FROM direct) AS is_direct
FROM affected a JOIN decision d ON d.id = a.id
WHERE d.status <> 'abandoned'
  AND NOT EXISTS (SELECT 1 FROM decision r
                  WHERE r.replaces_id = d.id AND r.status = 'decided')
  AND NOT EXISTS (SELECT 1 FROM ev WHERE t = 'decision' AND s = d.id);
```

### Resolving a flag

A user who [is allowed to](users.md#who-can-change-what) sets `resolution`, `resolved_by` and `resolved_at`. Use `still_holds` if the decision stands, or `decision_changed` if it was changed or replaced. Changing the decision is itself a triggering change.

## Checking a file

A valid file passes the checks in [users.md](users.md#checking-users) and [ledger.md](ledger.md#verifying-a-file), passes the checks in [versioning.md](../versioning.md#opening-a-file), returns `ok` from `PRAGMA integrity_check`, and returns no rows from `PRAGMA foreign_key_check` or from this query for loops in the tree:

```sql
WITH RECURSIVE up (start_id, id) AS (
  SELECT id, parent_id FROM decision WHERE parent_id IS NOT NULL
  UNION
  SELECT up.start_id, d.parent_id FROM up JOIN decision d ON d.id = up.id
  WHERE d.parent_id IS NOT NULL
)
SELECT start_id FROM up WHERE start_id = id;
```
