# Tool requirements

Behaviour required of any tool that presents or edits DAVE files. Storage is defined by each format version.

## Key terms

The key terms are the level-2 headings in [definitions.md](../docs/definitions.md).

- Every time a key term appears in the interface as a DAVE term, it MUST have a small `?` icon beside it. Text typed by users is exempt.
- The word and the icon MUST both be clickable, and MUST open the same bubble.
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

- The user MUST be able to view a situation from the point of view of any holder (a person or discipline) who has beliefs in it, and to return to the view of everyone's beliefs.
- From a point of view, the tool shows that holder's active beliefs. Decisions that rely on beliefs outside that point of view MUST stay visible, and the tool SHOULD show that those influences belong to someone else.
- Changing the point of view MUST NOT write to the file.

## Responding to change

- After any triggering change, the tool MUST raise review flags as the format version defines, in the same transaction as the change.
- It MUST show the user which decisions were flagged and why.
- It MUST NOT change or reopen a decision because of a flag. Only a person resolves a flag.
- It SHOULD offer a preview of which decisions a change would flag before the change is saved.

## Privacy

- Decision data MUST NOT be encrypted inside the file.
- Tools MUST tell users that anyone with the file can read it.
- Tools MUST NOT send decision data elsewhere without the user's agreement.
