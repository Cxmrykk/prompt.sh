# `prompt.sh`

Bash scripts for prompt engineering with basic markdown syntax. Used for human assisted non-agentic LLM programming (i.e. vibe coding).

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

Same `PREFIX` as install.

```bash
make uninstall
```

## Use

If unsure, first run `log_directory` or `log_files` with no arguments for options. They simply log markdown formatted files to standard output (building blocks for your prompt). Play around with them to get used to their parameters.

The standard process for a git repo is usually these three commands:

```bash
# 0. Fresh repo, create the prompt directory and exclude locally in .git
init_prompt

# 1. Modify prompt.sh to your heart's content, run from any directory to copy contents to clipboard
./prompt/prompt.sh

# 2. Copy the LLM's markdown response and replace the files automatically.
apply_changes
```

## Ignore files

`log_directory` leaves out anything matched by `prompt/.logignore`, which `init_prompt` creates. Git does the matching, so the syntax is exactly that of `.gitignore`.

- The file is found by searching upward from the logged directory.
- Patterns are relative to the directory containing `prompt/`, so `/dist` means the project's top-level `dist`.
- `-e <pattern>` adds a pattern and takes precedence over the file.
- `-i <path>` uses another file instead.
- `.gitignore` is not read. Repeat any patterns you need, especially for secrets.
- Nested repositories and submodules are skipped with a note. Log them separately. Patterns are then relative to the nested repository.

`log_files` ignores nothing.

## Needs

- Bash 4+, GNU Make
- `apply_changes`: `wl-paste`, `xclip`, `xsel` or `pbpaste`
- `prompt/prompt.sh`: `wl-copy`
- `log_directory`: Git, GNU coreutils for `--sort-top`, Python 3 for `--tree`

## Develop

See `AGENTS.md`.
