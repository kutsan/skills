# POSIX family: sh, bash, and zsh

Each rule sits at the widest level where it holds. Read the sections for your shell:

- **sh**: [All shells](#all-shells), [Sh only](#sh-only)
- **bash**: [All shells](#all-shells), [Bash and zsh](#bash-and-zsh), [Bash only](#bash-only)
- **zsh**: [All shells](#all-shells), [Bash and zsh](#bash-and-zsh), [Zsh only](#zsh-only)

## All shells

### Opening and closing

A script opens with its shebang, then strict mode as its own section gives it, then, if the script is here to stay, the environment lock. It closes with `main "$@"`.

```sh
export LC_ALL=C TZ=UTC
unset CDPATH
umask u=rwx,go=rx
```

`LC_ALL=C` is byte-wise, so a script that counts or classifies non-ASCII characters locks a UTF-8 locale instead. An inherited `CDPATH` makes `cd` print to stdout, corrupting captured output.

### Where strict mode goes blind

- **Conditions.** A function called from `if`, `while`, `!`, `&&`, or `||` runs with `errexit` off, so a failing command inside it is passed over. Call a function that must stop on failure as a plain statement, and keep conditions to predicates.
- **Substitutions.** `$(cmd)` passes its failure on only in a plain assignment. In a declaration (`local x="$(cmd)"`, `readonly`, `export`) or an argument (`f "$(cmd)"`), the failure is lost. Give it a line of its own: `local x`, then `x="$(cmd)"`, then `f "$x"`.
- **Trailing tests.** A function that ends in `test && action` fails whenever the test does, which kills its caller. Use an `if` block for a conditional action; `&&` chains commands that must all succeed.

Otherwise, let strict mode do the stopping. Add `|| return N` or `|| exit N` only to give a specific status or message, and `|| true` only where the failure is genuinely meaningless.

### Functions and values

- Define functions as `name() { ... }`. Declare every variable in them `local`, loop variables included; at top level, use `readonly`.
- Quote every expansion, in assignments and declarations too: `"$var"`, `"$(cmd)"`, `"$@"`.
- Return a scalar on stdout with `printf '%s\n' "$x"`, which prints any value verbatim where `echo` may interpret it. Exit status carries success, failure, or a predicate's answer. Errors and progress messages go to stderr, or a caller captures them as data.
- Call a function value through its variable: `"$fn" "$x"`. This replaces `eval`, which has no place in a script.
- Edit strings with parameter expansion over an external command: `"${path##*/}"` over `basename`, `"${file%.txt}"` over `sed`.
- Compose scalars one assignment per step: `lowered="$(lowercase "$title")"`, then `slug="$(hyphenate "$lowered")"`.

`map`, `filter`, and `reduce` take a function name, then the values, and stream results to stdout:

```sh
map() {
	local fn="$1" x
	shift
	for x in "$@"; do
		"$fn" "$x"
	done
}

filter() {
	local pred="$1" x
	shift
	for x in "$@"; do
		if "$pred" "$x"; then
			printf '%s\n' "$x"
		fi
	done
}

reduce() {
	local fn="$1" acc="$2" x
	shift 2
	for x in "$@"; do
		acc="$("$fn" "$acc" "$x")"
	done
	printf '%s\n' "$acc"
}
```

### Effects

- Contain a `cd` in a subshell: `( cd -- "$dir" && cmd )`.
- Check for a required command, and name the missing one:

```sh
if ! command -v curl >/dev/null; then
	printf '%s\n' 'curl is required' >&2
	exit 1
fi
```

- Create temp files at top level, just before `main "$@"`:

```sh
TMP_DIR="$(mktemp --directory)"
readonly TMP_DIR
trap 'rm --recursive --force -- "$TMP_DIR"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
```

The `EXIT` trap expands after `main`'s locals are gone, so the path is a top-level constant. The `INT` and `TERM` traps turn a kill into an ordinary exit, so the cleanup runs. `TMP_DIR` is for working files; to replace a file, create its temp file beside it with `mktemp "$file.XXXXXX"`, and remove that in the trap too.

### Options and exit statuses

- Parse options with a `while`/`case` loop over the arguments, since `getopts` handles short ones only. Accept `--`, and add a short alias only for a frequent option (`-h`).
- Exit 0 for success and `--help`, 2 for a usage error with the usage on stderr, and 1 for a failure the script detects itself. A failing command ends the script with its own status.

### Layout and names

- `snake_case` for functions and variables, `UPPER_SNAKE_CASE` for exported variables and `readonly` constants.
- `then` and `do` end the line of their `if`, `for`, or `while`, and the body gets its own lines. Use `case` from three branches up, with its patterns flush with `case`.
- Break a long command or pipeline with `\`:

```sh
git clone \
	--quiet \
	--depth 1 \
	--branch "$branch" \
	-- "$url"

list_users "$file" \
	| sort \
	| uniq --count
```

- Indent a multi-line literal with the code around it by using `<<-EOF`, which strips leading tabs.

## Bash and zsh

- `local -r` is the default in functions; plain `local` is for a loop variable or an accumulator. A value that needs its own assignment line is frozen after it: `local x`, `x="$(cmd)"`, `readonly x`.
- `[[ ... ]]` for string and file tests, `(( ... ))` for arithmetic and numeric comparison. Quote the right side of `==` unless you want a glob match.
- Arrays for lists, initialized where they are declared: `local -a files=()`, `local -A ages=()`. Expand them as `"${files[@]}"`.
- `{1..5}` or `for ((i = 0; i < n; i++))` for sequences.
- `"$(< "$file")"` to read a whole file, `<<<` to pass a string to stdin, `<(cmd)` to pass output as a file.
- List files with a glob, or with `find ... -print0` read by `while IFS= read -r -d '' file`, which survives any filename.
- Stream line by line, `while IFS= read -r line`, when you fold over the data once; fill an array only when you need it again.

## Sh only

- **Strict mode:** `set -o errexit -o nounset`. Older `/bin/sh` builds reject `pipefail`, so where a failure inside a pipeline matters, split the pipeline and check each stage.
- `local` isn't in POSIX, but every real `/bin/sh` has it. Keep it plain and assign it once: in dash, a `readonly` local breaks any function it calls that declares the same name.
- `[ ... ]` for every test, with `=` for strings and `-lt` for numbers. Join separate tests with `&&` and `||`.
- The positional parameters are the only list. To collect a stream into them, split on newlines with globbing off, so a value keeps its spaces and a `*` stays a `*`:

```sh
doubled="$(map double 1 2 3)"
set -o noglob
IFS='
'
set -- $doubled
unset IFS
set +o noglob
```

- Flags are the short POSIX ones, so the temp-file block above becomes `mktemp -d` (not in POSIX, but on every real system) and `rm -rf`.
- When you need a bash feature, switch the shebang to bash.

## Bash only

This opening needs bash 4.4 or later:

```bash
#!/usr/bin/env bash
set -o errexit -o nounset -o pipefail
shopt -s inherit_errexit nullglob
IFS=$'\n\t'
```

- `inherit_errexit` carries `errexit` into `$(...)`, `nullglob` turns a glob without matches into an empty list, and the shorter `IFS` keeps spaces from splitting words.
- `while ...; done < <(cmd)` keeps the loop in the current shell but hides `cmd`'s failure. Follow the loop with `wait "$!"`, which returns it.
- For context on an unexpected exit, add `set -o errtrace` and `trap 'printf "failed at line %s\n" "$LINENO" >&2' ERR`.
- Return a collection through a **nameref**. It resolves by name inside the function, so a local that shares the caller's variable name captures it: prefix every local in such a function with an underscore, and pass different arrays for input and output. `filter` and `reduce` follow the shape of this `map`:

```bash
map() {
	local -r _fn="$1"
	local -n _in="$2" _out="$3"
	local _x
	_out=()
	for _x in "${_in[@]}"; do
		_out+=("$("$_fn" "$_x")")
	done
}
```

## Zsh only

- **Strict mode:** `setopt ERR_RETURN NO_UNSET PIPE_FAIL WARN_CREATE_GLOBAL`, with option names in `UPPER_SNAKE_CASE`. `ERR_RETURN` ends the script like `errexit`, but by returning from each function, so the `EXIT` trap runs; `ERR_EXIT` inside a function skips it. `WARN_CREATE_GLOBAL` reports a variable that a function forgot to declare `local`.
- Strict mode misses a failure inside a pipeline that ends in a function or a loop, because zsh runs that last stage in the current shell. Put the stage in a subshell: `fetch_users | ( format_report )`.
- **Portable-first.** Default to forms that also parse in bash, such as `if ...; then` over `if ... { }` and `"${files[@]}"` over `$files`. Reach for a zsh-only form when nothing portable does the job:
  - `${(f)text}` splits on newlines, `${(s:,:)text}` on a delimiter
  - `${(k)ages}` lists an associative array's keys, where bash's `${!ages[@]}` is an error
  - `${(P)name}` expands the variable that `name` names, `${(q)text}` quotes for the shell
  - `*(N)` yields an empty list when nothing matches, where a plain glob stops the script; `*(.)` and `*(/)` match only files or directories
- Write associative-array keys bare, `${ages[some-key]}`: zsh treats quotes there as part of the key.
