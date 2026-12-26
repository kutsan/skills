# Nushell

The language changes often, so check a command with `help <command>` rather than from memory. Where this file is silent, follow the official [style guide](https://www.nushell.sh/book/style_guide.html), with tabs for indentation.

## Script shape

```nu
#!/usr/bin/env nu

$env.LC_ALL = 'C'
$env.TZ = 'UTC'
umask rwxr-xr-x | ignore

def filter-large [
	limit: filesize
]: table<name: string, size: filesize> -> table<name: string, size: filesize> {
	where size > $limit
}

# Print the large files in a directory
def main [
	directory: path # where to look
	--limit (-l): filesize = 1mb # smallest size to print
]: nothing -> nothing {
	ls $directory
	| select name size
	| filter-large $limit
	| to json
	| print
}
```

- Keep the blank line after the shebang, or the shebang becomes the first line of `--help`.
- Strict mode is built in: any error, a failing external command included, stops the script. Only `| ignore` hides a failure, so silence a command with `^cmd out> /dev/null`.
- The three lines after the shebang are the environment lock, for a script that is here to stay. It reaches external commands only. Native `date now` uses the machine's time zone, so convert it: `date now | date to-timezone UTC`.

## Types

Every command is **fully typed**: each parameter, each flag that takes a value, and the `input -> output` signature. A command that only has effects is `nothing -> nothing`.

- Use the narrowest type that fits: `path`, `duration`, `filesize`, or `datetime` over `string`; `list<int>` over `list`; `record<name: string, age: int>` over `record`. Reserve `any` for generic helpers.
- **Parse at the edge.** `from json`, `open`, and external commands return untyped data, which passes through a declared output type unchecked. An annotated `let` and a typed input are checked, so give the data its type where it enters: `let hosts: table<name: string, port: int> = open hosts.json`.

## Functional core

- `let` for every value, `const` for a top-level constant. A command takes what it needs as input, though it could read a top-level variable. `mut` is only for an accumulator that `reduce` or `generate` can't express.
- `each`, `where`, and `reduce` are the built-in `map`, `filter`, and `reduce`. `for` is for effects.
- The data a command transforms arrives through the pipeline; settings arrive as parameters.
- The last expression is the return value. `print` is an effect, so it belongs in `main`. Progress messages go to stderr with `print --stderr`.
- Type a function parameter as `closure`, and call it with `do $fn $x`.

## Effects

- `cd` and `$env` changes end with the command that made them. `def --env` leaks them to the caller, so leave it out.
- Mark every external command with `^`: `^git status`. A variable is always passed as one argument; spread a list with `...$args`. Only external commands need `--` before a variable; a native one never reads a variable as a flag.
- Where a failure is expected, capture it with `complete` and branch on `exit_code`.
- To replace a file, create its temp file beside it: `mktemp --tmpdir-path ($file | path dirname)`.
- `print` draws tables with borders. Convert output that another program reads with `to json` or `to text`.
- A script that reads stdin needs `#!/usr/bin/env -S nu --stdin`, and then receives it as the input of `main`.

```nu
def main []: nothing -> nothing {
	if (which curl | is-empty) {
		error make {msg: 'curl is required'}
	}

	let tmp_dir = mktemp --directory
	try {
		build-report $tmp_dir
	} finally {
		rm --recursive $tmp_dir
	}
}
```

## Options and exit statuses

- The signature of `main` is the option parser: it checks types and writes `--help`. Give each flag a long and a short form, and write a subcommand as `def 'main build' []`.
- At most two positional parameters; the rest are flags.
- `error make` reports a failure the script detects itself, and exits 1. Put it in an `if` guard above the return value, because a typed command that ends in a bare `error make` doesn't parse. Usage errors exit 1 too; leave the built-in status alone.

## Modules

- Import with `use ./users.nu [parse-user]`, naming what you use.
- `export def` only what other files call.

## Layout and names

- `kebab-case` for commands and flags, `snake_case` for variables and parameters, `UPPER_SNAKE_CASE` for environment variables. `--dry-run` is read as `$dry_run`.
- A comment directly above a command, and one after each of its parameters, becomes its `--help` text. Write both for `main` and every exported command.
- `[1 2 3]` without commas, `{name: 'Ada', age: 36}` with them, `{|x| $x + 1 }` with no space before the parameters.
- Continue a pipeline with `|` flush with its first stage.
- Break a long command by wrapping it in parentheses:

```nu
(
	^git clone
		--quiet
		--depth 1
		--branch $branch
		-- $url
)
```
