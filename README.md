# `prompt.sh`

Bash scripts for prompt engineering with basic markdown syntax. Used for human assisted non-agentic LLM programming (vibe coding).

- `apply_changes`: write code blocks from clipboard to files. Asks first.
- `init_prompt`: create a `prompt/` skeleton in the current directory.
- `log_directory`: print matching files in a directory as Markdown.
- `log_files`: print given files as Markdown.

## Install

```bash
make install
```

Goes to `~/.local/bin`. Change with `PREFIX=/some/dir`.

## Uninstall

```bash
make uninstall
```

Same `PREFIX` as install.

## Use

```bash
init_prompt
./prompt/prompt.sh
apply_changes
log_directory -t -e node_modules . .js .css
log_files README.md Makefile
```

Run `log_directory` or `log_files` with no arguments for options.

## Needs

- Bash 4+, GNU Make
- `apply_changes`: `wl-paste`, `xclip`, `xsel` or `pbpaste`
- `prompt/prompt.sh`: `wl-copy`
- `log_directory`: Python 3 for `--tree`

## Develop

See `AGENTS.md`.
