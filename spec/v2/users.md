# Users, version 2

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
| `owner` | Everything a contributor can, plus manage users, change the file's title, set the agent rules and the join rule, and hand over ownership |
| `contributor` | Add content, change their own content, comment on anyone's, and clear review flags |
| `viewer` | Look at the file, and manage their own profile, keys and identity links |

Being the owner gives no right to change other people's content.

Only `active` users can make changes, with three exceptions: an `invited` user can accept, someone can [join](#joining-without-an-invitation) where the file allows it, and an `inactive` user can ask for their name to be removed and [redact](#removing-a-name) it from their own text.

### Agent rules

The creator chooses these in `dave_file`. The current owner can change them later.

| Setting | When it is 1, agents can |
| --- | --- |
| `agents_can_own` | Create a file, or accept ownership of one |
| `agents_can_decide` | Set their own decision to `decided`, or change its chosen option |
| `agents_can_resolve_flags` | Resolve a review flag |

Agents who are contributors can always hold beliefs, comment and add open decisions. An agent that is the owner MUST NOT change the agent rules. `agents_can_own` MUST NOT be set to 0 while an agent is the owner.

### Join rule

`anyone_can_join` in `dave_file` says whether people can add themselves as users. The creator chooses it, and the current owner can change it later. Event: `join_rule_changed`. An agent that is the owner MUST NOT change it. See [Joining without an invitation](#joining-without-an-invitation).

## Who can change what

**Only the user who entered a row can change or delete it.** That is the user in `created_by`. Nobody else can, not even the owner. Everyone else can comment on it.

- A user with the contributor or owner role can add their own situations, statements, decisions, holders and comments.
- They can also add their own priorities and preferences about anyone's decision.
- They can also add their own beliefs, validations and conflicts about anyone's statement. These are separate records, and they leave the statement as it was.
- They can also attach their own options, influences, compromises and smaller decisions to anyone's decision. Each belongs to the user who added it. An influence can refer to anyone's belief or decision.
- Attaching something does not change the decision. Only its author can change its wording, status, chosen option, rationale or parent. The author cannot edit or delete what others attached, but can comment on it.
- A statement MUST NOT be edited once another user has a belief in it, has validated it or has a priority about it, because that would change what they agreed to. Add a new statement instead. In the same way, an option MUST NOT be edited once another user's decision has chosen it or another user has a preference for it, and a compromise MUST NOT be edited once another user has a priority about it.
- A row MUST NOT be deleted while another user's row or comment refers to it. Withdraw the belief or abandon the decision instead.
- Agent rules apply on top of these rules.

Two kinds of row have no single author:

- **Review flags.** Any active contributor or the owner can clear a flag, unless they are an agent and `agents_can_resolve_flags` is 0. `resolved_by` and `resolved_at` always record who cleared it and when. Clearing a flag gives no right to change the decision. A cleared flag MUST NOT be changed again.
- **User records.** See [Joining and leaving](#joining-and-leaving) and [Changing a name](#changing-a-name).

### Comments

A `comment` can be about any content row, or another comment. `subject_table` and `subject_id` MUST refer to a row that exists. A comment is its author's own work, so only they can edit it. Adding one is not a triggering change.

### Replacing a decision

If a decision's author cannot change it, another user can enter a new decision that replaces it. The original stays exactly as it was.

- `replaces_id` can refer to your own decision, one whose author is `inactive`, or one whose author is an agent that is not allowed to decide. To question anyone else's decision, comment on it.
- A replacement normally has the same `parent_id` as the decision it replaces.
- Once the replacement is `decided`, the original is **replaced**. Tools MUST show this on both, and keep the original visible.
- Until then, or if the replacement is abandoned, the original stands.
- Following `replaces_id` MUST NOT lead back to the starting decision.

## Recording beliefs for others

The rules in this section apply to priorities and preferences in the same way.

`belief.holder_id` is who believes the statement. `belief.created_by` is who entered it.

- To record your own belief, use a `holder` of kind `user`. Each user enters their own holder row.
- To record the belief of someone who is not a user, use a `holder` of kind `person`. For a discipline, use `discipline`.
- A user MUST NOT record a belief held by another user.
- If a `person` later becomes a user, they add their own beliefs. What others recorded for them stays as it was, and they can comment on it.

## Joining and leaving

| Step | Who | Change | Ledger event |
| --- | --- | --- | --- |
| Invite | Owner | Add a user with status `invited` | `user_invited` |
| Accept | Invited user | Status becomes `active` | `user_accepted` |
| Decline | Invited user | Delete the user, or return them to `inactive` if they have contributed | `user_removed` or `user_left` |
| Remove | Owner, or the user | Delete the user, if they have not contributed | `user_removed` |
| Leave | The user, or the owner | Status becomes `inactive` | `user_left` |
| Return | Owner | Status becomes `invited` | `user_invited` |
| Change role | Owner | `role` changes | `role_changed` |
| Change an agent's human or model | Owner or responsible human | The column changes | `agent_changed` |
| Change the agent rules | Owner | `dave_file` changes | `agent_rules_changed` |

### Joining without an invitation

If `anyone_can_join` is 1, a person who is not a user can add themselves, in one transaction:

1. Add a `dave_user` row with a new id, `kind` `human`, `role` `contributor` and `status` `active`. Event: `user_joined`. The ledger entry belongs to the new user.
2. If they sign, add their `user_key` row.

- This is how someone can open a file they were given and record their own point of view.
- They have the rights of any contributor: they add their own entries and cannot change anyone else's. The owner can change their role or remove them like any other user.
- An agent MUST NOT add itself. The owner invites it.
- A user who is `invited` or `inactive` MUST NOT join again as someone new. They accept, or ask the owner to invite them back.
- If `anyone_can_join` is 0, only the owner can add users.

### Rules for joining and leaving

- How an invitation reaches someone is up to the tool.
- A user has **contributed** if they have a ledger entry for any table except `dave_user`, `user_past_name`, `identity_link`, `user_key` and `user_discipline`. Accepting an invitation or editing a profile is not a contribution.
- A user who has contributed MUST NOT be deleted. They can only become inactive.
- To remove a user who has not contributed, delete their rows in those tables, in one transaction. The ledger keeps the removed user's id, who removed them and when, but not their name. Never use the id again.
- If an `owner_handover` names the user, or they are the `responsible_user_id` of an agent, they cannot be deleted. They become inactive instead. Event: `user_left`.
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

These steps change no content. All of these ledger entries belong to the new owner. Existing content keeps its ids and `created_by`, so everyone keeps credit for their work. The ledger continues from the original, so the earlier history and signatures can still be verified.

Anyone who has a file can do this. Tools MUST show that a successor is a different file and who started it.

## Identity

The id of a user in the file is certain. Which real person it belongs to is not. Version 1 does not define how to prove that link.

- `display_name` and `email` are claims. `email` is optional.
- `identity_link` optionally connects a user to another system. `method` says how, `provider` says which system (a URL where possible) and `subject` is the account's id there. `verified_at` is when a tool last checked it.
- Suggested `method` values are `oidc`, `saml`, `email` and `account` (a tool's own user name and password system). Others are allowed, such as a future zero-knowledge proof. Tools MUST preserve links they do not understand.
- A link recorded in the file is only a claim. A tool that relies on one MUST check it with the provider.
- Passwords, password hashes, one-time codes, access tokens and private keys MUST NOT be stored in the file.

## Changing a name

A user can change their own `display_name`. In the same transaction, add the old name to `user_past_name`. Event: `name_changed`. Tools MUST let users see past names and when each was replaced.

## Removing a name

Any user can ask for their name to be removed, including after they leave. This is different from changing it: the old names are erased. The user or the owner does this in one transaction:

1. Set `display_name` to an unused pseudonym such as `Former user 3`, `is_pseudonym` to 1 and `email` to NULL. Do not add the old name to `user_past_name`.
2. Delete the user's `user_past_name` and `identity_link` rows.
3. Offer to delete their `user_discipline` rows, which might identify them.
4. Delete `carryover` rows for this user and for the rows deleted above.

The ledger event is `user_pseudonymized`. Set `PRAGMA secure_delete = ON` before the transaction and run `VACUUM` after it, because SQLite can otherwise leave deleted text in the file. In WAL mode, also run a truncating checkpoint.

The name may also appear in text that people wrote. The tool MUST search for it and show the matches. Each author can replace the name in their own rows, including rows in append-only tables. This is **redaction**. Event: `redacted`. It is not a triggering change, and it is allowed even where a statement could not otherwise be edited. Nobody can redact another user's text, so ask the author.

The user's id, work and public keys stay. The tool MUST tell the user that:

- the name remains in any matches that were not redacted, and list them;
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

-- Beliefs recorded for another user.
SELECT b.id FROM belief b JOIN holder h ON h.id = b.holder_id
WHERE h.kind = 'user' AND h.user_id <> b.created_by;

-- Priorities and preferences recorded for another user.
SELECT p.id FROM priority p JOIN holder h ON h.id = p.holder_id
WHERE h.kind = 'user' AND h.user_id <> p.created_by;

SELECT p.id FROM preference p JOIN holder h ON h.id = p.holder_id
WHERE h.kind = 'user' AND h.user_id <> p.created_by;
```
