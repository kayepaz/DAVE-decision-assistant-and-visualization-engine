# Ledger, version 2

Status: **draft**. Structure is in [schema.sql](schema.sql).

The ledger records every change to a DAVE file and who made it. It makes tampering visible. It does not prevent it.

## What it can reveal

| Change made outside the rules | Hash chain | + signatures | + checkpoint kept elsewhere |
| --- | --- | --- | --- |
| Accidental damage, or an edit made directly in the database | Yes | Yes | Yes |
| An edit by someone who also rebuilds the ledger | No | Yes, where they alter entries signed by others and cannot replace those users' keys unnoticed | Yes, for entries up to the checkpoint |
| A user rewriting their own signed entries | No | Only if someone else signed a later entry | Yes, for entries up to the checkpoint |
| Removing the newest entries | No | No | Yes, for entries up to the checkpoint |
| Replacing the whole file, with new users and keys | No | Only if a reader knows the real public keys | Yes |
| A false statement entered through a tool in the normal way | No | No | No |

So:

- The hash chain is required.
- Signatures are optional for each user, and recommended.
- Checkpoints are the strongest check, if they are kept where the person editing the file cannot change them.
- Dates in the ledger are claims by the tool that wrote them.

## Recording a change

Every insert, update and delete in any table, except `ledger_entry` and `row_seal`, adds one `ledger_entry` in the same transaction. If a transaction changes one row several times, record only the final result.

| Column | Value |
| --- | --- |
| `seq` | The previous `seq` plus 1, starting at 1, with no gaps |
| `user_id` | The user who made the change |
| `recorded_at` | When |
| `tool` | Tool name and version, such as `example-tool/1.2.0` |
| `action` | `insert`, `update` or `delete` |
| `table_name`, `row_id` | The row. For `dave_file`, the id is `1`. For `carryover`, it is `from_version/table_name/row_id`. |
| `row_hash` | Hash of the row after the change; NULL for a delete |
| `event` | An event name from below or [users.md](users.md), or empty |
| `details` | A JSON object, `{}` if empty |
| `prev_hash` | The previous entry's `entry_hash`; 64 zeros for the first |
| `entry_hash` | Hash of this entry |
| `key_id`, `signature` | See [Signatures](#signatures); NULL if unsigned |

- Entries are never changed or deleted.
- When an entry changes a user's `kind`, `role`, `status`, `responsible_user_id` or `agent_model`, an `agents_can_*` rule or `anyone_can_join`, `details` MUST have each changed column with its old and new values, such as `{"role":["viewer","contributor"]}`. For an insert, the old value is null.
- `details` MUST NOT contain names, email addresses, identity links or free text, because it can never be removed. A change of display name is recorded, but the names themselves are only in `dave_user` and `user_past_name`.

The first entry creates the file. It has `seq` 1, `table_name` `dave_file`, event `file_created`, and `{"file_id":"..."}` in `details` with the agent rules and the join rule. It is followed by the first owner's `dave_user` row, then their `user_key` row if they sign. All belong to the owner.

Other events defined here are `successor_started`, with `{"file_id":"...","previous_file_id":"..."}`, `migrated`, with `{"from":1,"to":2}`, `key_added`, with `{"public_key":"..."}`, and `key_revoked`.

## Hashing a row

1. Make a new random 32-byte salt for every insert and update.
2. Build the JSON object `{"row": {...}, "table": "<table_name>"}`. `row` has every column of the row, including NULLs. TEXT is a string, INTEGER is a number and NULL is null.
3. Serialize it with the JSON Canonicalization Scheme (RFC 8785), as UTF-8.
4. `row_hash` is SHA-256 of the 32 salt bytes followed by those bytes.
5. Store the salt and `seq` in `row_seal`, replacing that row's previous seal. For a delete, delete the seal.

All salts, hashes, keys and signatures are stored as lowercase hexadecimal.

Replacing the salt matters for privacy. Once the old salt is gone, nobody can guess an old name and confirm it against the old hash.

## Hashing an entry

Build a JSON object with these columns of the entry: `seq`, `user_id`, `recorded_at`, `tool`, `action`, `table_name`, `row_id`, `row_hash`, `event`, `details` (as the stored string), `prev_hash` and `key_id`. Serialize it with RFC 8785 as UTF-8. `entry_hash` is its SHA-256.

## Signatures

- The algorithm is Ed25519 (RFC 8032). The signed message is the ASCII text `DAVE-LEDGER:` followed by `entry_hash`.
- `user_key` holds public keys. Each is also in the `details` of its `key_added` entry, which is what verification uses, so entries by a removed user can still be checked. Private keys MUST stay outside the file. Use a new key for each file, so that keys do not link a person's files together.
- An entry MUST be signed with a key of the same `user_id`.
- A user's first active key is added by an entry signed with that new key. Later keys are added by entries signed with a key that is already active.
- Once a user has an active key, all of their entries MUST be signed.
- A key is revoked by setting `revoked_at`. The user does this, or the owner does if the key is lost. The revoking entry may be signed by the key it revokes. No later entry may use that key. A user with no active key can then add a first key again.
- Signatures show that the same key was used. They do not show who a person is. Compare public keys through another channel if that matters.

## Checkpoints

A checkpoint is this line of text:

```text
DAVE-CHECKPOINT:1:<file_id>:<seq>:<entry_hash>
```

It names the latest entry when it was made. Keep it outside the file, such as in an email to all users. A file matches a checkpoint if its entry with that `seq` has that `entry_hash`. A successor file also matches checkpoints of the files it came from, for entries before its `successor_started` entry. Take `file_id` from the `file_created` or `successor_started` entry in force at that `seq`.

## Verifying a file

1. `seq` runs from 1 without gaps. Each `prev_hash` matches the entry before, and each `entry_hash` is correct.
2. Each signature is valid, and the key rules above hold at every entry. Each `user_id` is in `dave_user` or was deleted by an entry with the event `user_removed`.
3. For each row in every table except `ledger_entry` and `row_seal`, there is one `row_seal`. Its `seq` is the latest entry for that row, and the recalculated hash equals that entry's `row_hash`.
4. Every `row_seal` has a row. The latest entry for every other row in the ledger is a `delete`.
5. `file_id` and `previous_file_id` match the latest `file_created` or `successor_started` entry.
6. If the user provides checkpoints, each one matches.

Report one of these results:

| Result | Meaning |
| --- | --- |
| `broken` | A check failed. Say which entry or row. |
| `consistent, unsigned` | Checks 1 to 5 passed. No entry is signed. |
| `consistent, partly signed` | Checks 1 to 5 passed. Some users with entries have never added a key; say which. |
| `consistent, signed` | Checks 1 to 5 passed. Every user with entries added a key, and signed every entry from then on. |

For the last two, also report the `seq` of the newest signed entry. Because entries are linked, a signature also covers every entry before it.

Add `matches checkpoint <seq>` if check 6 was done and passed.

After a migration, hashes cover the rows in their new form. The person who migrated the file vouches for that step, so keep the original copy.

## Several copies and simultaneous changes

How several people work at once is up to the tool, as long as [no data is lost](../tool-requirements.md#working-at-the-same-time). These rules keep the ledger correct:

- Entries are written one after another. Immediately before writing, inside the transaction, check that the newest `seq` and `entry_hash` are the ones you last read. If not, read the changes first.
- Two copies that were changed separately share entries up to the point where they split. To combine them, keep one ledger and add the other copy's changes to it as new entries, each belonging to the user who made the change. Users with keys sign their own. Never splice entries from one ledger into another.
