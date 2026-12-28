# Script modules

Each script is a module in its own directory, `scripts/<name>/`, with a `main.sh` entry point. The directory name becomes the installed command name, and the Makefile and `install.sh` discover modules automatically.

Keep `main.sh` limited to the shebang, includes and a `main` function, and split everything else into files with a single responsibility. Pull those files in with a line containing only `# @include <path>`, relative to the file containing it. Never use `source`, because each module is compiled into one standalone script.

Keep code in other languages in its own file (such as `.awk` or `.py`) and include it inside a quoted heredoc. Put helpers used by more than one module in `scripts/common/`, which must not contain a `main.sh`.

Do not edit or commit anything in `build/`. Run `make` after every change to check that all modules still compile.

# Compatibility

Everything must work on any Linux distribution and on macOS without extra tools:

- Start scripts with `#!/usr/bin/env bash` and stay compatible with Bash 3.2. This rules out associative arrays, `${name,,}`, `${name^^}`, `mapfile`, `read -i` and fractional `read -t` timeouts, unless there is a fallback.
- Avoid options that only GNU tools have, such as `stat --printf`, `sed -i` without a suffix and `readlink -f`.
- Avoid `{n,m}` in awk regular expressions, because older versions of mawk do not support it.

`install.sh` is run with `sh`, so it must be POSIX compatible. It also loads `scripts/common/clipboard.sh`, so the same goes for that file.
