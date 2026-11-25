# Shell embedded in other files

Makefile recipes, CI `run:` steps, Dockerfile `RUN`, and `package.json` scripts hold shell inside another format.

- Write for the interpreter the host runs, as its config or docs name it; when that is `/bin/sh`, follow [posix.md](posix.md).
- The command-level rules apply in full: quoting, `--`, long flags, explicit notation, locked tools.
- Join dependent commands with `&&` so the first failure stops the step.
- Once a snippet needs a conditional, a loop, or a function, move it into a script file and call that; the script gets strict mode, functions, and the full Done means check.
