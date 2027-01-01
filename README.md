# DAVE: Decision Assistant and Visualization Engine

DAVE helps people make complex decisions that cross several disciplines, and understand those decisions later.

A big decision is rarely one decision. It is a tree of smaller ones, each resting on things people believed at the time. Some of those beliefs were checked. Many were not. When one turns out to be wrong, it is hard to see what else should be reconsidered. DAVE exists to make that visible.

## Goals

DAVE should let you:

- **Record the smaller decisions** made on the way to a larger one.
- **Record the key influences** on each decision.
- **Track validation:** whether each influence can be validated, and whether it has been.
- **Record the compromises** made to reach each decision.
- **See what a change affects.** When a fact or assumption changes, DAVE flags every decision in the tree that may need another look.
- **Know who contributed what,** whether they are a person or an AI agent.
- **See the situation from different points of view,** such as an engineer's, an accountant's or a neighbour's.

DAVE does not make decisions for you, and a flag does not mean a decision was wrong. It means something the decision relied on has changed.

## An example

*This example is invented.*

A town is deciding how to replace an old footbridge. The choice of a timber bridge rests on a smaller decision to reuse the old foundations. That rests on the engineer's belief that the foundations are sound, which nobody has tested yet.

Months later a survey finds that the foundations are not sound. DAVE flags the foundation decision, and then the bridge decision above it. It also shows what the town gave up when it chose timber, so people can reconsider with the full picture.

## Who it is for

DAVE is for anyone making a decision that matters, has several parts and involves more than one kind of expertise. It is also for the people who later need to know why that decision was made.

## Key terms

Precise definitions matter in DAVE. These are the most important ones:

| Term | Quick definition |
| --- | --- |
| [Situation](docs/definitions.md#situation) | The boundaries that contain the scope of the decision in question. |
| [Decision](docs/definitions.md#decision) | A choice between options, made within a situation, that records what influenced it and what was given up. |
| [Belief](docs/definitions.md#belief) | A statement someone holds to be true, with who holds it, how confident they are, and what would change their mind. |
| [Assumption](docs/definitions.md#assumption) | A belief that a decision relies on before it is validated. |
| [Point of view](docs/definitions.md#point-of-view) | The situation seen through one person's or discipline's beliefs. |

[All definitions](docs/definitions.md)

## DAVE files

DAVE keeps its data in `.DAVE` files. Each one is an ordinary SQLite database, so your decisions are never locked inside one tool.

- **Files are not encrypted.** Anyone who has the file can read everything in it. Store and share it with that in mind.
- **Files can reveal tampering.** Every change is recorded with who made it. Digital signatures and checkpoints kept elsewhere make this much stronger.
- **Files never hold passwords.** Signing in is up to each tool.
- **Files are strictly versioned.** Every file says exactly which version of the format it uses.
- **Files can move both ways between versions.** Each new version comes with instructions for upgrading and for downgrading.

## What is in this repository

This is the DAVE specification: the shared rules for building tools that read and write DAVE files. The tools themselves live in other repositories.

| Document | What it covers |
| --- | --- |
| [Definitions](docs/definitions.md) | What every key term means |
| [Specification index](spec/README.md) | Where tool builders and AI agents should start |
| [Permissions](PERMISSIONS.md) | Commercial use, credit and the DAVE name |
| [Governance](GOVERNANCE.md) | Who decides, and how to propose a change |
| [Changelog](CHANGELOG.md) | What changed in each version |

**Status:** version 1 of the file format is a draft. It can still change, so do not keep real decisions in it yet.

## License

Copyright © 2027 Kaye Pasenau ([@kayepaz](https://github.com/kayepaz)).

You may use, share and adapt this specification for non-commercial purposes, with credit, under the [Creative Commons Attribution-NonCommercial 4.0 International license](LICENSE) (CC BY-NC 4.0). Businesses may also build DAVE tools for their own work, and sell apps that open DAVE files, if they credit the project. Other commercial uses may need permission. A changed version needs its own name that includes DAVE, such as "DAVE Plus". [Permissions and the DAVE name](PERMISSIONS.md) has the details.

If you use DAVE in a product or a business, please [let us know](../../issues/new?template=use-notice.yml).

The decisions you record in a DAVE file are yours. This license makes no claim on them.
