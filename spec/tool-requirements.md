# Tool requirements

Behaviour required of any tool that presents or edits DAVE files. Storage is defined by each format version.

## Key terms

The key terms are the level-2 headings in [definitions.md](../docs/definitions.md).

- Every time a key term appears in the interface as a DAVE term, it MUST have a small `?` icon beside it. Text typed by users is exempt.
- The word and the icon MUST both be clickable, and MUST open the same bubble.
- Where a term is the label of a control that does something else, such as a tab or a button, the icon beside that control opens the bubble instead of the word.
- The bubble MUST show the term's quick definition, word for word.
- The bubble MUST have a "more details" link to that term's heading in `definitions.md`.
- The word and icon MUST be reachable by keyboard and labelled for screen readers.
- Tools SHOULD ship a copy of the definitions so bubbles work offline.

## Visualization

- A tool MUST be able to show a situation's decisions as a tree, with smaller decisions under larger ones.
- For each decision it MUST be possible to see its options, influences, compromises and open review flags.
- Influences MUST be visibly distinguished as facts, assumptions, refuted beliefs or other decisions. Colour MUST NOT be the only distinction.
- Flagged decisions MUST be visible in the tree, including when they are inside a collapsed branch.

## Points of view

- The user MUST be able to view a situation from the point of view of any holder (a user, another person or a discipline) who has beliefs, priorities or preferences in it, and to return to the view of everyone's beliefs.
- From a point of view, the tool shows that holder's active beliefs, priorities and preferences. Decisions that rely on beliefs outside that point of view MUST stay visible, and the tool SHOULD show that those influences belong to someone else.
- Changing the point of view MUST NOT write to the file.
- A tool SHOULD let a user go through what a decision rests on and record their own beliefs, priorities and preference.
- A preference MUST be shown as that holder's own, and never as the decision's outcome.

## Responding to change

- After any triggering change, the tool MUST raise review flags as the format version defines, in the same transaction as the change.
- It MUST show the user which decisions were flagged and why.
- It MUST NOT change or reopen a decision because of a flag. Only a user who is allowed to can resolve a flag.
- It SHOULD offer a preview of which decisions a change would flag before the change is saved.

## Users

- Before any change, a tool MUST know which user is making it. How people sign in is up to the tool.
- When creating a file, a tool MUST ask the creator to choose each `agents_can_*` rule, and `anyone_can_join` where the version has it, and MUST explain them in plain language.
- It MUST be possible to see who entered any item, who holds a belief, and whether each is a human or an AI agent.
- A tool MUST let users comment on other people's content and attach their own entries to other people's decisions. It MUST NOT let them edit what someone else entered.
- It MUST show who attached each entry, and SHOULD tell a decision's author when someone attaches something to it.
- A tool MUST NOT let an AI agent act under a human's user id.
- Tools MUST tell users that roles are rules for tools, and do not stop someone from opening or editing the file directly.

## Working at the same time

The tool maker decides how to handle several people using a file at once. Allowing one user at a time is acceptable, and so is allowing simultaneous edits. Either way:

- A tool MUST NOT lose or silently overwrite anyone's data.
- If two changes conflict, the tool MUST keep both until a user who is allowed to has chosen.
- If a tool combines separate copies of a file, it MUST keep the originals until the user confirms the result.
- A tool MUST tell users how it handles this, including whether it is safe to put the file in a shared or synced folder.

## Tampering

- A tool MUST verify the ledger when it opens a file, and MUST tell the user about any problem before allowing changes.
- It MUST use the result names in the format version, and MUST NOT call a file safe, authentic or tamper-proof.
- It MUST be able to export a checkpoint and compare a file with one. It SHOULD remind users to keep checkpoints outside the file.
- It MUST NOT repair a broken ledger silently.

## Privacy

- Passwords, password hashes, one-time codes, access tokens and private keys MUST NOT be stored in a DAVE file.
- Before storing an email address or outside account, a tool MUST tell the user that anyone with the file can read it.

- Decision data MUST NOT be encrypted inside the file.
- Tools MUST tell users that anyone with the file can read it.
- Tools MUST NOT send decision data elsewhere without the user's agreement.
