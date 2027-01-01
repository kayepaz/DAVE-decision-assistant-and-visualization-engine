# Versioning

Applies to every DAVE format version.

## Version numbers

- A format version is a whole number, starting at 1. There are no minor versions.
- Any change to tables, columns, constraints, allowed values or the meaning of stored data MUST create a new version. Clarified wording that changes none of these MUST NOT.
- The version is stored in SQLite's `PRAGMA user_version`. This is the only authority on a file's version.
- A version is `draft` until the BDFL declares it `final`. A final version's schema and meaning MUST NOT change.
- A draft can change without a new number. `dave_file.format_status` records `draft` or `final`. Files marked `draft` have no compatibility guarantee, and tools MUST warn before storing real data in one.

## Opening a file

Check, in order:

1. The file is a SQLite 3 database. Otherwise reject it.
2. `PRAGMA application_id` is `1145132613` (`0x44415645`, ASCII `DAVE`). Otherwise reject it.
3. `PRAGMA user_version` is a version the tool supports. If not, the tool MUST NOT write to the file. It MUST tell the user the file's version and the versions it supports.

A tool MUST NOT guess at an unknown version, and MUST NOT upgrade or downgrade a file without the owner's agreement. Anyone may migrate a separate copy.

## Required migrations

Every version N after 1 MUST be published with:

- `spec/vN/schema.sql`: the complete schema for a new file.
- `spec/vN/upgrade.sql`: version N-1 to N.
- `spec/vN/downgrade.sql`: version N to N-1.

A migrated file MUST have the same tables, columns and constraints as one created from that version's `schema.sql`. To cross several versions, apply each step in order.

## Running a migration

1. [Verify the ledger](v1/ledger.md#verifying-a-file). If it reports a problem, stop and tell the user.
2. Close other connections. Copy the file, and keep the copy until the user confirms the result.
3. Set `PRAGMA foreign_keys = OFF`. This has no effect inside a transaction, so do it first.
4. Begin one transaction with `BEGIN IMMEDIATE`.
5. Run the script. It sets `user_version` and does not contain `BEGIN` or `COMMIT`.
6. Record the migration in the ledger: one entry with the event `migrated` for each row that was added, deleted or has different content or columns, including `carryover` rows. Scripts cannot do this, because SQL cannot compute the hashes.
7. Run `PRAGMA foreign_key_check` and `PRAGMA integrity_check`. On any problem, roll back.
8. Commit, then set `PRAGMA foreign_keys = ON`.

Get migration scripts only from this specification or the tool itself. A tool MUST NOT execute SQL found inside a DAVE file.

## Downgrading without losing data

An older version may have no place for newer data. Every version therefore includes a `carryover` table. The structure of `carryover`, `ledger_entry` and `row_seal`, and the way hashes are computed, MUST stay the same in all versions.

- `downgrade.sql` MUST put every value the older version cannot hold into `carryover`, one row per source row and version step. `payload` is a JSON object of column names and values.
- `row_id` is the `id` of the source row. A row from a table that does not exist in the older version is stored whole.
- `upgrade.sql` MUST restore the `carryover` rows written by its matching downgrade, then delete them. If a row's original or a row it refers to has since been deleted, the carryover row MUST be left in place.
- If a value was carried over but the older version still shows an approximation of it, and that approximation was edited, the edit wins.
- Tools MUST preserve `carryover` rows, and MUST NOT interpret or edit them. The one exception is [removing a name](v1/users.md#removing-a-name).
- Before downgrading, a tool MUST tell the user which data the older version will not show.

Result: upgrading, or downgrading and then upgrading, with no edits in between, loses nothing. The ledger gains the entries that record the migrations.

## Publishing a version

1. Add `spec/vN/` with the specification, schema and both migrations.
2. Test that a new and a migrated file have the same structure, and that downgrading then upgrading the example data restores it exactly, apart from the ledger. Verify the ledger after each step.
3. Update the [index](README.md) and [changelog](../CHANGELOG.md).
4. The BDFL marks it final and tags the commit `format-vN`.
