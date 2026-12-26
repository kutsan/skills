---
name: playbook
description: Write or update a playbook, the steps to take each time a recurring situation comes up, as a markdown checklist. Use when the user asks for a playbook or runbook, or for changes to one.
---

# Playbook

A playbook tells its reader what to do in a situation that keeps coming up: when X happens, do Y. Its goal is consistent action: whoever runs it, on whichever run, takes the same steps.

Its reader is a returning reader: mid-task, glancing at the next box, doing it, moving on. Write for them.

## Process

1. **Settle what you don't know.** Look it up first: in what the user gave you, in the project, in the documentation. A value you still lack becomes a placeholder, and a fork with two short paths becomes a branch. Ask the user only what would change the whole procedure (which situation, which platform, what "done" means), all in one message. Done when nothing rests on a silent guess.
2. **Draft** to the reference below. Take commands and menu paths from the user's material or documentation you have read. One you could not check gets a Warning at its step saying so.
3. **Cut.** Reread the draft as the returning reader and delete every line they would skip, unless it earns its place under [Steps](#steps). Done when nothing is left to delete: most steps are a title and a command. Then check that every placeholder used in a command is still declared, and every command is still complete.
4. **Deliver.** Your reply carries what the playbook can't: what you guessed, and where you departed from the user's material.

## Properties

These two are fixed. Everything after them is a default with a reason: when a task fights a default, serve the reason.

- **Self-contained.** Someone handed only this file can finish. Every value is declared, every term defined, every command complete, and links are its only outside references.
- **Replayable.** It reads the same on the tenth run as on the first. Boxes are unticked, and each value that changes between runs is a placeholder. Commands read secrets from a prompt, the clipboard, or a secret manager, which keeps them out of shell history. Where running a step twice would do harm, the step says how to tell it is already done.

## Sections

In this order, so the reader always knows where to look. Leave out any section with nothing real to say, except Rollback.

- **Title and opening.** The title names the outcome. Two or three sentences say when to reach for this playbook and what the reader ends up with. Add how long it takes or what is at risk when that would change their plans.
- **Concepts.** At most the two or three ideas the reader must hold to make the decisions in the steps. Add a `mermaid` diagram when how the pieces connect is the hard part.
- **Prerequisites.** A plain list, one line each, of what to have before starting: access, tools, files. Declare each placeholder once with what it is and a real example, and write it in code everywhere, as `<UPPER_SNAKE>`. State what you took for granted on an `Assumes:` line. Name any decision that is costly to change later, and the step that makes it.
- **Steps.** The whole procedure, under this one heading.
- **Verification.** The one check that proves the outcome was reached.
- **Rollback.** The shortest way back to the start, in the same format as the steps, and the point of no return if there is one. When there is no way back, say so.
- **Troubleshooting.** The two or three failures you would bet on: symptom, cause, fix.
- **Sources.** The few links worth opening, with the date you checked them.

## Steps

- A step is a `- [ ]` checkbox with a short imperative title: one action or one check. The checkbox lines alone read as the outline.
- Its body nests two spaces under the title, with a blank line between its parts and between steps. The command goes in a fenced block with its language.
- Write commands with long flags, one argument per line once there are three or more.
- Every other line has to earn its place: a reason when a first-time reader would otherwise skip or botch the step, `Expect:` when the result decides what happens next, what to do on failure when failure is likely or costly.
- A Warning sits directly above the risky or irreversible step it guards, unindented so it stays separate from the step before.
- A decision is one `If …:` line per case.
- Past about seven steps, group them under headings named for what each group achieves. A group ends on a checkpoint, a step that proves it worked.

## Style

- Standard markdown that also reads well as plain text. Write every link as `[text](url)`.
- A callout is a quote opening with a bold label: `> **Warning:**`, `> **Note:**` or `> **Tip:**`. Use one for what a step's own sentence can't carry.
- Tables for lookups with short cells, a list where a cell would need a sentence.
- Second person, short sentences, direct verdicts. A new term gets a plain definition where it first appears. Lists nest two levels at most.
- Be opinionated: pick one path and commit. A branch is for a fork in the reader's situation.
