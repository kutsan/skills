---
name: functional-shell-conventions
description: Functional shell conventions for POSIX sh, bash, zsh, and Nushell scripts. Use when writing or editing a shell script or module (.sh, .bash, .zsh, .nu, or a shell shebang), or shell embedded in Makefiles, CI steps, Dockerfiles, or package.json scripts.
---

# Functional Shell Conventions

One root, **predictability**: the same construct chosen every time, so a script's behavior is legible from its text. **Functional core, imperative shell** gets us there: logic in pure functions over immutable values, side effects quarantined at the edges. When a choice between forms is otherwise arbitrary, pick the one written here.

## Choose the shell

A file commits to **one shell, declared by its shebang**: `#!/usr/bin/env <shell>`, or one that enters a [locked environment](#reproducibility). An existing file keeps its shell. A new script is bash, unless one of these holds:

- **POSIX sh**: it must run where bash may be absent, such as a minimal container or a `/bin/sh` hook.
- **Zsh**: the project's scripts are already zsh, or it needs a feature only zsh has.
- **Nushell**: the project's scripts are already Nushell, or the user asks for it.

Before writing, read the reference for that shell. It holds the syntax that realizes every rule below:

- sh, bash, or zsh: [references/posix-family.md](references/posix-family.md)
- Nushell: [references/nushell.md](references/nushell.md)

## Functional core

- **Pure functions.** A function reads only its arguments and piped input, and writes only its return channel. One that reads `$VERBOSE` from the environment is reading a global: make it an argument. One that changes directory, sets the environment, writes a file, or exits is _impure_ and belongs at the edges.
- **Immutable values.** Declare a value once and leave it. Only a loop variable or an accumulator changes, and it stays local to its function. A transform reads its input and emits a fresh result.
- **Functions as values.** Reach for `map`, `filter`, and `reduce` over a named function before writing a bespoke loop.
- **Composition.** Build large transforms from small ones in a pipeline, and wrap the pipeline in a function to name it.
- **Recursion** where the data is recursive, such as a tree.

## Effects at the edges

`main` and a thin layer of I/O wrappers carry every effect; the pure core never sees one.

- `main` checks that the external commands it needs exist before its first effect, so a missing one fails before anything changes.
- Effects are idempotent: a second run leaves the same state as the first. Create a directory only if absent, check before appending, and replace a file whole by writing a temp file in the same directory and moving it into place. `mktemp` makes files private, so set the mode before the move.
- Temp files are created at the edge, beside the code that removes them on exit. The core receives their paths as arguments.

## Style

- **Tabs** for indentation, in every shell. One blank line between top-level functions.
- **Single quotes** around a string, unless it needs expansion or escapes; then double quotes.
- **Long flags** wherever the command supports them: `grep --quiet`, `curl --silent --location`. A long flag names its behavior, so the line reads without a trip to the man page. _Supports_ means in the version the script runs with.
- **One argument per line** once a command has three or more flags, or flags with long values. The command and its subcommand stay on the first line, a flag keeps its value beside it, and everything after is indented one tab. `set -o` options stay on one line.
- **Explicit notation** when a value can be written several ways: `chmod u=rwx,go=rx` over `chmod 755`, `kill -s TERM` over `kill -15`.
- **`--` before variable arguments** to commands that accept flags: `rm -- "$file"`.
- **Long pipelines** put each stage on its own line, starting with `|`.
- **Names.** Functions are verbs (build index, parse args), predicates start with `is` or `has`, collections are plural (`files`, `users`). One-letter names only for a loop counter or the element in a generic helper or one-line closure.
- **Script options** all have a long form (`--dry-run`, `--output <dir>`), and `--help` prints the usage to stdout.

## Reproducibility

A script that is here to stay behaves the same on every machine and years from now, because its shell, every tool it calls, and every setting it reads is **locked**. Committing a script means it stays. A one-off script, run once and thrown away, uses whatever the machine has and skips this section.

- Lock the shell itself and every external command (`curl`, `sed`) to an exact version in the project's own tool manager, such as a Nix flake or mise, with its lockfile committed. When the project has none, ask before adding one: that choice shapes every contributor's setup.
- Run the script inside that environment, through the tool manager's run command or a shebang that enters it.
- Lock downloads too: a versioned URL, plus a checksum verified before the file is used.
- Lock the locale, time zone, and file mode mask at the top of the script, as the shell's reference shows. A script that prints local time leaves the time zone alone.
- POSIX sh is the exception: it runs on systems you don't provision, so the standard is its lock. Call only POSIX utilities, with POSIX flags.

## Embedded snippets

Makefile recipes, CI steps, Dockerfile `RUN`, and `package.json` scripts hold shell inside another format.

- Write for the interpreter the host runs, as its config or docs name it. When that shell isn't locked, keep to POSIX sh syntax.
- Stop at the first failure: join dependent commands with `&&`, or put them on separate lines in Nushell, which stops by itself.
- The command-level rules still apply in full: quoting, `--`, long flags, explicit notation, and locked tools.
- Once a snippet needs a conditional, a loop, or a function, move it into a script file and call that.

## Done means

Every rule in this file and in the sections of the reference for your shell holds on every line you wrote or touched. Sweep the touched lines against each rule in turn before finishing: every touched line, not most.
