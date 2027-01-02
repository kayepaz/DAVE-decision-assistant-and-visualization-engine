# Changelog

File format versions are whole numbers. See the [versioning rules](spec/versioning.md).

## Version 2 (draft)

- Added priorities and preferences, so a file can hold each person's point of view: how much each thing matters to them, and what they would choose.
- Added the join rule. The owner can let anyone who has the file add themselves and their own point of view.
- Upgrades from version 1, and downgrades to it, lose nothing.

## Version 1 (draft)

- First draft of the definitions, file format and tool requirements.
- Added users: one owner at a time, contributors, viewers and AI agents, with every item attributed to a user. Users can change only their own work, and comment on everyone's.
- Added the ledger, which can reveal tampering.
- Clarified three cases found while building the first tool: review flags are never deleted, some users without contributions can only become inactive, and someone who has left can still redact their name from their own text.
