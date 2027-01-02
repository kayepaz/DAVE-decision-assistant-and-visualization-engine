# DAVE definitions

These are the official meanings of DAVE's key terms. Tools, documents and discussions should use them consistently.

Each entry starts with a **quick definition**, which is the text a tool shows in its help bubble. The details follow. The heading links are stable, so a tool can link straight to a term.

## Situation

**Quick definition:** The boundaries that contain the scope of the decision in question.

A situation says what is in scope and what is out. Decisions, and the statements that beliefs are about, belong to a situation. The same question can have a different answer in a different situation, so context always travels with the decision.

*Example: replacing the town footbridge, within this year's budget, excluding the road bridge upstream.*

## Decision

**Quick definition:** A choice between options, made within a situation, that records what influenced it and what was given up.

A decision can contain smaller decisions, which together form a decision tree. An open decision has no chosen option yet.

*Example: build the new footbridge in timber.*

## Belief

**Quick definition:** A statement someone holds to be true, with who holds it, how confident they are, and what would change their mind.

Recording a statement as a belief both qualifies it and makes it possible to challenge. Two holders can believe the same statement with different confidence, and they can believe statements that contradict each other. DAVE keeps both beliefs and does not pick a winner.

*Example: the engineer is 70% confident that the old foundations are sound. A failed core sample would change their mind.*

## Assumption

**Quick definition:** A belief that a decision relies on before it is validated.

A belief is an assumption because of how it is used. If no decision relies on it, it is only a belief. Once it is confirmed, it is a [fact](#fact).

*Example: reusing the foundations relies on the engineer's untested belief that they are sound.*

## Point of view

**Quick definition:** The situation seen through one person's or discipline's beliefs and priorities.

It can also include the option they would choose in each decision.

An AI agent that is a user can hold beliefs, so it has a point of view too.

Changing the point of view changes which beliefs are shown. It never changes the recorded decisions.

*Example: from the accountant's point of view, the bridge is mainly a question of maintenance cost.*

## Priority

**Quick definition:** How much something matters to one person or discipline when they consider a decision.

People can agree on every fact and still choose differently, because different things matter to them. A priority is about one decision: the same statement can matter a lot in one and not at all in another. It says nothing about whether the statement is true, which is what a [belief](#belief) is for.

*Example: headroom matters a lot to a tall person and not at all to a short one.*

## Statement

**Quick definition:** A claim that can be believed, doubted or checked.

A statement is the claim alone, without anyone's confidence in it. Keeping it separate lets several people hold beliefs about the same claim, and lets it be validated once for all of them.

*Example: "The old foundations are sound."*

## Fact

**Quick definition:** A belief whose statement has been validated and confirmed.

A fact can stop being one. If a later validation refutes the statement, every decision that relied on it is flagged.

*Example: a survey confirmed that the river is 18 metres wide at the crossing.*

## Influence

**Quick definition:** A belief or another decision that affected a decision.

Each influence says how it affected the decision, and whether it was key. An influence is key if the decision might have gone another way without it.

*Example: the belief that the foundations are sound was a key influence on reusing them.*

## Validation

**Quick definition:** A check of whether a statement is true, with its method, evidence and outcome.

The outcome is confirmed, refuted or inconclusive. Some statements cannot be validated, and recording that is useful too.

*Example: a core sample refuted the statement that the foundations are sound.*

## Compromise

**Quick definition:** Something given up to reach a decision, and the reason it was given up.

*Example: the town accepted more maintenance in return for a lower building cost.*

## Discipline

**Quick definition:** A field of expertise that can hold beliefs about a situation.

*Example: structural engineering, accounting or ecology.*

## Review flag

**Quick definition:** A notice that something a decision relied on has changed, so the decision may need another look.

A flag never changes a decision. A user reviews it, then records whether the decision still holds.

*Example: the bridge decision is flagged because the foundation decision below it was flagged.*

## User

**Quick definition:** A person or AI agent who takes part in a DAVE file and is credited for what they add.

Each user has a permanent id in the file. A user who has contributed can become inactive but is never removed, so their work stays attributed. A user who has not contributed can be removed. They can ask for their name to be replaced with a pseudonym.

Someone who is not a user can still hold a belief. A user records it for them, and DAVE keeps both who believes it and who entered it.

*Example: the engineer who adds their belief about the foundations.*

## Owner

**Quick definition:** The one user who is responsible for a DAVE file and invites others to it.

A file always has exactly one owner. Ownership can be handed to another user, who must accept it. Owning the file does not allow someone to change other people's work.

*Example: the town's project manager hands the file to their replacement.*

## Contributor

**Quick definition:** A user who can add to a DAVE file and comment on other people's work.

A contributor can change only what they entered themselves.

*Example: an accountant who adds a belief about building costs.*

## Comment

**Quick definition:** A remark by one user about something in a DAVE file, which leaves the original unchanged.

Only the person who entered something can change it. Everyone else comments, or adds entries of their own, such as a belief or an influence.

*Example: the accountant comments that the foundation decision should wait for a survey.*

## Viewer

**Quick definition:** A user who can look at a DAVE file but does not change its contents.

*Example: a council member who follows the decision.*

## AI agent

**Quick definition:** A user that is software acting with some independence, with a human who is responsible for it.

The file records which model the agent uses. Each file has its own rules for whether agents can own it, make final decisions or resolve review flags.

*Example: a research agent that looks up timber prices and records what it believes.*

## Ledger

**Quick definition:** The record of every change to a DAVE file, which can reveal tampering.

Each entry says who changed what, and when. Entries are linked, so a change made outside the ledger shows up. A determined person can rebuild an unsigned ledger, so signatures and checkpoints give stronger protection.

*Example: the ledger shows that the agent added its belief on 1 January.*

## Checkpoint

**Quick definition:** A short code that records the state of a DAVE file, kept somewhere else so the file can be checked against it later.

*Example: the owner emails everyone a checkpoint after each meeting.*
