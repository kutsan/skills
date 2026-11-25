---
name: functional-shell-conventions
description: Functional shell conventions for POSIX sh, bash, and zsh. Use when writing or editing shell scripts (.sh, .bash, .zsh, or a shell shebang), zsh startup files and autoloaded functions, or shell embedded in Makefiles, CI steps, Dockerfiles, or package.json scripts.
---

# Functional Shell Conventions

One root — **predictability**: the same construct chosen every time, so a script's behavior is legible from its text and a class of bugs never occurs.

**Functional core, imperative shell** is how we get there: logic expressed as pure functions, immutable values, and composition; side effects quarantined at the edges. Adhere to it wherever the dialect allows.

A file commits to **one dialect, declared by its shebang** — never mix them. A new script defaults to bash; choose POSIX sh when it must run where bash may be absent (minimal containers, `/bin/sh` hooks), and zsh for files an interactive zsh sources or a feature only zsh has. Before writing, read the dialect's file; it holds the concrete syntax that realizes the tenets below:

- [posix.md](posix.md) — portable scripts (`#!/usr/bin/env sh`)
- [bash.md](bash.md) — bash scripts, the default
- [zsh.md](zsh.md) — zsh scripts, executed or sourced (prompts, hooks, completions)

Shell embedded in another file's format (Makefile recipes, CI steps, Dockerfile `RUN`, `package.json` scripts) also follows [embedded.md](embedded.md).

When a choice between forms is otherwise arbitrary, pick the one written here.

## The functional paradigm (all shells)

### Pure functions

A function is _pure_ when it reads only its arguments and writes only its return channel — no global read or written, no file touched, no environment mutated. Same inputs, same output, every time.

- Return scalars on **stdout**; return collections by the dialect's indirection. Reserve the exit status for success/failure, not data.
- Pass every input explicitly. A function that reads `$VERBOSE` from the environment is reading a global — make it an argument.
- A function that `cd`s, `export`s, writes a file, or calls `exit` is _impure_; push that work to the edges.

### Immutability

- Declare a value once, never reassign: `readonly` at top level; in functions, `local -r` (bash, zsh) or a plain `local` assigned once (POSIX sh, see [posix.md](posix.md)).
- The exception is a loop variable or accumulator inside a function (`x` and `acc` in `reduce`): declared `local`, it lives and changes in that one function only.
- Treat collections as values — a transform reads its input read-only and emits a fresh result rather than mutating in place.

### First-class & higher-order functions

A function name is a first-class value: pass it as a string, invoke it through the variable (`"$fn" "$@"`). Functions that take or return functions — `map`, `filter`, `reduce`, `compose` — are the vocabulary. Reach for them before writing a bespoke loop; each dialect file gives the concrete implementation.

### Composition

Build large transforms from small pure ones:

- **Pipelines** — the shell's native left-to-right composition, one process per stage. Prefer them when each stage streams.
- **Nested calls** — right-to-left composition for scalars: `f "$(g "$(h "$x")")"`.
- **A named helper** when a composition recurs (portable — command substitution and positional parameters only):

```sh
chain() { # chain val f g h  ==  h(g(f(val)))
	local acc="$1" fn
	shift
	for fn in "$@"; do
		acc="$("$fn" "$acc")"
	done
	printf '%s' "$acc"
}
```

Wrap a pipeline in a function to name the composition; it is itself pure if every stage is.

### Recursion

For naturally recursive problems (tree walks, fold-style accumulation), recursion reads clearer than a state-mutating loop. Each call costs a stack frame and each `$(...)` a subshell fork, so loops still win for very deep iteration — recurse for clarity, not by default.

### Effects at the edges

Side effects are unavoidable at the boundaries: I/O, processes, environment. Concentrate them.

- `main` and a thin layer of I/O wrappers carry every read, write, `cd`, `exec`, `export`, and `trap`. The pure core never sees them.
- `main` checks required external commands with `command -v` before its first effect, so a missing dependency fails before anything changes.
- Contain an unavoidable `cd` in a subshell: `( cd -- "$dir" && cmd )` does not change the caller's working directory.
- Effects are idempotent: a second run leaves the same state as the first. Create with `mkdir --parents`, replace a file whole (write a temp file, then `mv` it into place), and check before appending.
- A function passed a tempfile path stays pure; one that _creates_ the tempfile does not. Create temp files at top level, just before `main "$@"`, together with the traps that remove them, and pass the path down as an argument:

```sh
TMP_DIR="$(mktemp --directory)"
readonly TMP_DIR
trap 'rm --recursive --force -- "$TMP_DIR"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
```

The single-quoted trap expands at exit, after `main`'s locals are gone (and zsh fires an `EXIT` trap set inside a function when that function returns), so the path lives at top level. The `INT` and `TERM` traps turn a kill into an ordinary exit, which runs the `EXIT` trap; without them the cleanup is skipped.

## Common rules (all shells)

- **Safety over brevity.** Strict mode on every executable script (its syntax is in each dialect file) and `local` on every function variable, loop variables included. Verbosity that prevents a class of bugs is cheaper than the bug.
- **Quote every expansion:** `"$var"`, `"$(cmd)"`, and `"${array[@]}"` where arrays exist — in assignments and `local` declarations too (older dash word-splits `local x=$1`). Single-quote literals containing `$`, backticks, or backslashes to opt out of expansion entirely.
- **`--` before variable arguments** to commands that accept flags: `rm -- "$file"`, `cd -- "$dir"`.
- **Long flags wherever the command supports them:** `grep --quiet`, `curl --silent --show-error --location`, `set -o errexit`. A long flag names its behavior, so the line reads without a trip to the man page. _Supports_ means in every version the script can run with: a locked tool's locked version (see Reproducibility); otherwise every platform the script targets, where GNU tools carry long forms their BSD/macOS counterparts lack (`sed --regexp-extended`, `mkdir --parents`) and POSIX specifies utilities with short flags only. Keep the short flag wherever any of them lacks the long one.
- **Explicit notation for values:** when a flag or argument accepts several notations for the same value, write the one that spells out its meaning: `install --mode=u=rw,go=r` over `--mode=644`, `chmod u=rwx,go=rx` over `chmod 755`, signal names over numbers (`trap cleanup EXIT`, `kill -s TERM`).
- **`if` blocks for conditional actions;** `&&` only chains commands that must all succeed. A `test && action` list whose test fails hands that failure to its function when it runs last, and strict mode then kills the caller.
- **`printf '%s\n' "$x"` over `echo "$x"`.** `echo` interprets `-e`/`-n`/backslashes inconsistently across shells and versions.
- **Errors to stderr:** `printf '%s\n' "msg" >&2`.
- **Never `eval`** — it breaks referential transparency and invites injection. Use the dialect's indirection instead.
- **Scripts take long options.** Every option a script accepts has a long form (`--dry-run`, `--output DIR`), a short alias only for frequent ones (`-h`), plus `--help` and `--`. Parse them with a `while`/`case` loop over the arguments, since `getopts` handles short options only.
- **Exit statuses.** 0 for success, `--help` included (help goes to stdout); 2 for a usage error, with the usage on stderr; 1 for a failure the script detects itself. Under strict mode, a failing command ends the script with that command's own status.
- **Naming.** `snake_case` for functions and variables; `UPPER_SNAKE_CASE` for exported variables and `readonly` constants. Function names are verbs (`build_index`, `parse_args`); predicates start with `is_`/`has_` and return via exit status; array variables are plural (`files`, `users`). One-letter names only inside tight numeric loops (`i`, `j`).
- **Formatting.** Indent with tabs, `case` patterns flush with `case`, continuation lines one tab in. Every `if`, `for`, and `while` body on its own lines, one blank line between top-level functions, and long commands broken with `\` continuations.

## Reproducibility (all shells)

A script behaves the same on every machine and years from now, because every tool it calls and every setting it reads is **locked**.

- Declare every external command the script calls (`curl`, `sed`, the interpreter itself) in a package manager's manifest at an exact version, with the lockfile committed beside it. The lockfile is the script's contract; whatever the machine's `PATH` happens to hold is not.
- Run the script inside that locked environment, through the package manager's run command or a shebang that enters it, so every command resolves to its locked version. A standalone script carries its pins inline, in a form its package manager reads from the script itself.
- Lock with the package manager the project already uses for tools. When it has none, ask before introducing one: that choice shapes every contributor's setup.
- Lock downloads too: a versioned URL plus a checksum verified before the file is used. A moving target such as `latest` breaks the lock.
- A script for systems you don't provision (the POSIX sh case) can't count on a package manager, so the POSIX standard is its lock: POSIX utilities only, with POSIX-specified flags.

Every executed script also locks the environment settings that change tool output, right after strict mode:

```sh
export LC_ALL=C TZ=UTC
unset CDPATH
umask u=rwx,go=rx
```

`LC_ALL=C` fixes sort order, character classes, and messages, and exists on every system; it is byte-wise, so a script that counts or classifies non-ASCII characters locks a UTF-8 locale instead. `TZ=UTC` fixes `date`. An inherited `CDPATH` makes `cd` print the directory it found on stdout, corrupting captured output. `umask` fixes the mode of every file the script creates. A file sourced into an interactive shell locks none of these, since they would change the user's session.

## Done means

Every rule in this skill holds on every line you wrote or touched: this file, the dialect file, and [embedded.md](embedded.md) where it applies. Every touched line — not most.

1. The shell linter and formatter available for the dialect report nothing: no linter findings, no formatter diff. Silence a finding only where the deviation is deliberate (`local` in POSIX sh, the `set --` split), as narrowly as the linter allows, with a comment saying why.
2. Sweep the touched lines against every rule, for what the tools can't see. Where no tool parses a file, or none is installed, the sweep carries it alone; say so in your report.
