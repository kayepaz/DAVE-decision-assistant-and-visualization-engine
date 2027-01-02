# DAVE specification index

Audience: tool builders and AI agents. For an introduction, read the [project README](../README.md).

Read in this order:

1. [Definitions](../docs/definitions.md): normative meaning of every term.
2. [Versioning](versioning.md): version numbers, upgrades and downgrades. Applies to every format version.
3. [Tool requirements](tool-requirements.md): behaviour required of any DAVE tool.
4. Format versions:

| Format version | Status | Specification | Users | Ledger | Schema | Example data |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Draft | [file-format.md](v1/file-format.md) | [users.md](v1/users.md) | [ledger.md](v1/ledger.md) | [schema.sql](v1/schema.sql) | [example.sql](v1/example.sql) |
| 2 | Draft | [file-format.md](v2/file-format.md) | [users.md](v2/users.md) | [ledger.md](v2/ledger.md) | [schema.sql](v2/schema.sql), [upgrade.sql](v2/upgrade.sql), [downgrade.sql](v2/downgrade.sql) | [example.sql](v2/example.sql) |

Use version 2 for new files.

## Building a tool

- This repository is the whole specification. Do not rely on rules or definitions from anywhere else.
- Record the commit of this repository that your tool was built from. Both versions are drafts, so a schema can change while its `user_version` stays the same. Files made from different commits may not be compatible.
- Create files by running `schema.sql` unchanged. Embed the quick definitions from [definitions.md](../docs/definitions.md) word for word.
- Use `example.sql` as a test. Your ledger code is correct if it reports the result and checkpoint given at the top of that file, and can reproduce its hashes.
- If the specification is unclear, contradictory or missing something, [open an issue](../../../issues) here. Do not invent a rule that affects what is stored in the file.
- Read [Permissions and the DAVE name](../PERMISSIONS.md) for credit and naming.

Not defined yet: proving that a user id belongs to a real person. How people sign in, how invitations are sent, how several people work at once and how the interface looks are for each tool to decide, within the [tool requirements](tool-requirements.md).

## Conventions

- MUST, MUST NOT, SHOULD and MAY have the meanings in RFC 2119 and RFC 8174 when capitalized.
- The SQL files are part of the specification. If prose and `schema.sql` disagree about structure, `schema.sql` wins; report the conflict as an issue.
- This repository holds no tool code. SQL that defines or migrates the format belongs here; anything else that runs belongs in a tool's repository.
