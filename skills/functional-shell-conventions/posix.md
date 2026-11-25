# POSIX sh — portable scripts

The lowest common denominator: no arrays, no `[[`, no namerefs, no process substitution. The paradigm still holds — collections stream through stdout and the positional parameters instead of arrays.

- **Shebang:** `#!/usr/bin/env sh`.
- **Strict mode:** `set -o errexit -o nounset`. `pipefail` entered POSIX only in 2024 and older `/bin/sh` builds reject it, so portable scripts go without — if a pipeline's intermediate failures matter, restructure it or check status per stage.
- **Functions:** `name() { ... }`. `local` isn't POSIX, but every real `/bin/sh` (dash, busybox, bash) has it — use it. Locals stay plain `local`, assigned once and left unchanged: dash's `local` takes no `-r`, and `readonly` on a local stops every function it calls from declaring a local of the same name (`local: name: is read only`).
- **Tests:** `[ ... ]` / `test` only. Quote both operands (`[ "$x" = "$y" ]`); use `=`, not `==`. Join separate `[ ]` with `&&`/`||`, not `-a`/`-o`.
- **Arithmetic:** `$(( ... ))` for values; numeric comparison via `[ "$a" -lt "$b" ]`.

## Higher-order over positional parameters

No arrays needed. Each helper takes a function name and streams results on stdout:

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
	printf '%s' "$acc"
}
```

Collect a stream back into the positional parameters with `set --`, the one place unquoted word splitting is wanted. Split on newlines only and with globbing off, so a value keeps its spaces and a `*` stays a `*`:

```sh
set -o noglob
IFS='
'
set -- $(map double 1 2 3)
unset IFS
set +o noglob
```

## Recursion

```sh
factorial() {
	if [ "$1" -le 1 ]; then
		printf '1'
		return
	fi
	printf '%s' "$(($1 * $(factorial "$(($1 - 1))")))"
}
```

## Files & bashisms

- **Files:** `cmd < file` and `"$(cat file)"` — `$(< file)` is a bashism. Heredocs: `<<EOF`, or `<<-EOF` to strip leading tabs.
- **Avoid bashisms:** `[[`, `((` as a command, arrays, namerefs, `<(...)`, `&>`, `${var:l}`, `${var/a/b}`. If you need one, switch the shebang to bash rather than emulating it.
