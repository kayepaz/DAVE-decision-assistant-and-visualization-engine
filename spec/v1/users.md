# Users, version 1

Status: **draft**. Structure is in [schema.sql](schema.sql). Every change described here is also recorded in the [ledger](ledger.md).

These are rules for tools. A DAVE file is not encrypted, so they cannot stop someone from editing it directly. The ledger exists to reveal that.

## Users

- A user is a `dave_user` row. Its `id` is permanent within the file and its successors. Never give one user's id to another.
- A file has exactly one `owner` at all times.
- An agent MUST have a `responsible_user_id` that refers to a `human`, and an `agent_model` that names the model it uses. Update `agent_model` before the agent writes with a different model.
- An active agent's responsible human MUST be active. When that human leaves, first give the agent another responsible human who agrees, or make it inactive.
- `user_discipline` is optional. A user can have several disciplines.

## Roles

| Role | Can do |
| --- | --- |
| `owner` | Everything a contributor can, plus manage users, set the agent rules and hand over ownership |
| `contributor` | Add content, and change what the next section allows |
| `viewer` | Look at the file, and manage their own profile, keys and identity links |

Only `active` users can make changes, with two exceptions: an `invited` user can accept, and an `inactive` user can ask for their name to be removed.

### Agent rules

The creator chooses these in `dave_file`. The current owner can change them later.

| Setting | When it is 1, agents can |
| --- | --- |
| `agents_can_own` | Create a file, or accept ownership of one |
| `agents_can_decide` | Set a decision to `decided`, or change its chosen option |
| `agents_can_resolve_flags` | Resolve a review flag |

Agents who are contributors can always propose options and hold beliefs. An agent that is the owner MUST NOT change the agent rules. `agents_can_own` MUST NOT be set to 0 while an agent is the owner.

## Who can change what

| Content | Who can change it |
| --- | --- |
| A belief whose holder is a user | That user only |
| A belief whose holder is not a user | The user who entered it (`created_by`) only |
| A statement | The user who entered it, and only while every belief in it is theirs to change; otherwise add a new statement |
| A decision | The user who entered it, or the owner |
| A review flag | The user who entered the flagged decision, or the owner |
| Any other content row | The user who entered it, or the owner |

- Anyone with the contributor or owner role can add rows, including options, influences and compromises on someone else's decision.
- To disagree with a belief, add your own. Not even the owner can edit someone else's belief.
- Agent rules apply on top of this table.

## Recording beliefs for others

`belief.holder_id` is who believes the statement. `belief.created_by` is who entered it.

- To record your own belief, use a `holder` of kind `user`.
- To record the belief of someone who is not a user, use a `holder` of kind `person`. For a discipline, use `discipline`.
- A tool MUST NOT let one user record a belief held by another user.
- If a `person` later becomes a user, the owner can change that holder to kind `user`, with that user's agreement. The user then controls those beliefs.

## Joining and leaving

| Step | Who | Change | Ledger event |
| --- | --- | --- | --- |
| Invite | Owner | Add a user with status `invited` | `user_invited` |
| Accept | Invited user | Status becomes `active` | `user_accepted` |
| Decline or cancel | Owner, for either side | Delete the user, or return them to `inactive` if they have ledger entries | `user_removed` or `user_left` |
| Leave | The user, or the owner | Status becomes `inactive` | `user_left` |
| Return | Owner | Status becomes `invited` | `user_invited` |
| Change role | Owner | `role` changes | `role_changed` |
| Change an agent's human or model | Owner or responsible human | The column changes | `agent_changed` |
| Change the agent rules | Owner | `dave_file` changes | `agent_rules_changed` |

- How an invitation reaches someone is up to the tool.
- Only a user with no ledger entries of their own can be deleted. Accepting an invitation creates one, so from then on a user can only become inactive. Before deleting a user, delete their identity links and disciplines.
- The owner cannot leave without handing over first.

## Handing over ownership

1. The owner adds an `owner_handover` row with status `offered`. Event: `owner_offered`. Only one offer can be open.
2. The other user, who MUST be active, accepts. In one transaction: the offer becomes `accepted`, the old owner becomes a `contributor`, then the other user becomes the `owner`. The ledger entries belong to the user who accepts. Event: `owner_changed`.

The other user can instead decline, and the owner can withdraw the offer. Event: `owner_offer_closed`.

### When the owner is gone

If the owner dies or cannot be reached, nobody can take over the file. Start a **successor file** instead:

1. Copy the whole file, including its ledger. Leave the original unchanged.
2. In one transaction in the copy:
   1. Set `previous_file_id` to the old `file_id`, and give `file_id` a new UUID. Event: `successor_started`.
   2. Close any open handover as `withdrawn`.
   3. Make the old owner an inactive `contributor`.
   4. Make the person starting the file its active `owner`, adding them as a user if they are not one. Agents can do this only if `agents_can_own` is 1.
   5. Make every other user `inactive`, except the responsible human of an owner that is an agent. The new owner can invite them again, and they keep their ids.

All of these ledger entries belong to the new owner. Existing content keeps its ids and `created_by`, so everyone keeps credit for their work. The ledger continues from the original, so the earlier history and signatures can still be verified.

Anyone who has a file can do this. Tools MUST show that a successor is a different file and who started it.

## Identity

The id of a user in the file is certain. Which real person it belongs to is not. Version 1 does not define how to prove that link.

- `display_name` and `email` are claims. `email` is optional.
- `identity_link` optionally connects a user to another system. `method` says how, `provider` says which system (a URL where possible) and `subject` is the account's id there. `verified_at` is when a tool last checked it.
- Suggested `method` values are `oidc`, `saml`, `email` and `account` (a tool's own user name and password system). Others are allowed, such as a future zero-knowledge proof. Tools MUST preserve links they do not understand.
- A link recorded in the file is only a claim. A tool that relies on one MUST check it with the provider.
- Passwords, password hashes, one-time codes, access tokens and private keys MUST NOT be stored in the file.

## Removing a name

Any user can ask for their name to be removed, including after they leave. The user or the owner does this in one transaction:

1. Set `display_name` to an unused pseudonym such as `Former user 3`, `is_pseudonym` to 1 and `email` to NULL.
2. Delete the user's `identity_link` rows.
3. Offer to delete their `user_discipline` rows, which might identify them.
4. Delete `carryover` rows for this user and their identity links.
5. Search all other text for the old name and email, show the matches, and offer to replace them. This is **redaction**: it can change any text, including append-only tables and rows other users entered, but only to remove the name. Event: `redacted`. A redaction is not a triggering change.

The ledger event for the other steps is `user_pseudonymized`. Set `PRAGMA secure_delete = ON` before the transaction and run `VACUUM` after it, because SQLite can otherwise leave deleted text in the file. In WAL mode, also run a truncating checkpoint.

The user's id, work and public keys stay. The tool MUST tell the user that:

- older copies and backups of the file still have the name;
- a public key used elsewhere could still identify them;
- people who know the project might still work out who they are.

Ledger hashes do not reveal the old name; [ledger.md](ledger.md#hashing-a-row) explains why.

## Checking users

These queries MUST return no rows:

```sql
SELECT 'not exactly one owner' WHERE (SELECT count(*) FROM dave_user WHERE role = 'owner') <> 1;

SELECT a.id FROM dave_user a JOIN dave_user h ON h.id = a.responsible_user_id
WHERE h.kind <> 'human' OR (a.status = 'active' AND h.status <> 'active');

SELECT u.id FROM dave_user u, dave_file f
WHERE u.role = 'owner' AND u.kind = 'agent' AND f.agents_can_own = 0;

SELECT d.id FROM user_discipline d JOIN holder h ON h.id = d.holder_id
WHERE h.kind <> 'discipline';
```
