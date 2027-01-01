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

## Conventions

- MUST, MUST NOT, SHOULD and MAY have the meanings in RFC 2119 and RFC 8174 when capitalized.
- The SQL files are part of the specification. If prose and `schema.sql` disagree about structure, `schema.sql` wins; report the conflict as an issue.
- This repository holds no tool code. SQL that defines or migrates the format belongs here; anything else that runs belongs in a tool's repository.
