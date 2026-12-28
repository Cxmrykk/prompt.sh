# `prompt.sh`

Bash scripts for prompt engineering with basic markdown syntax. Used for human assisted non-agentic LLM programming (i.e. vibe coding).

- `apply_changes`: write code blocks from clipboard to files, then go through any cleanup commands. Asks first.
- `init_prompt`: create a `prompt/` skeleton for the current directory, with commands that log its files.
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

# 2. Copy the LLM's markdown response, replace the files automatically and run any cleanup commands.
apply_changes
```

## Cleanup commands

The generated `prompt/task.md` asks the model to end with a "Cleanup" section if there are commands to run, such as removing old files. After the prompt for writing the files, `apply_changes` lists these commands and offers to go through them one by one:

| Key | Action                                                             |
| --- | ------------------------------------------------------------------ |
| `r` | Run the command.                                                   |
| `a` | Run it and all remaining commands. Asks again if one of them fails. |
| `s` | Skip it.                                                           |
| `e` | Edit it. The result is shown again before it runs.                 |
| `q` | Quit without running the rest.                                     |

- Cleanup commands are `bash`, `sh`, `shell` or `zsh` code blocks without a path. They must come after the last file or be under a "Cleanup" heading.
- They run in Bash, starting in the current directory. Directory changes and variables carry over to later commands.
- Multi-line commands, such as loops, are kept together. Editing them opens `$VISUAL` or `$EDITOR`.
- They are offered even if you decline the file changes. Press `CTRL+C` at a prompt to quit altogether.

## Generated commands

`init_prompt` scans the current directory and fills `prompt/prompt.sh` with `log_files` and `log_directory` commands. Run it from the top level of the project.

- `-m <size>` sets the size limit, for example `-m 90000`, `-m 50KB` or `-m 2MB`. The default is 150KB.
- `-n` prints the result without writing anything.
- `-f` regenerates an existing `prompt/prompt.sh`, discarding your edits to it. The other files are never overwritten.

Files matched by `.gitignore` or `prompt/.logignore` are left out. Files over the size limit are listed in an array, where commenting out a line includes that file again:

```bash
# Excluded files over 150 KB. Comment out a line to include that file.
XF=(
  src/file1.js         # 212.4 KB
  # src/data/file2.js  # 313.5 KB
)

log_directory -g src .css .js -x "${XF[@]}"
```

- Binary files are listed there too if they share an extension with text files. Otherwise they are left out.
- Oversized files in the project root or without an extension are commented out `log_files` lines instead.
- Sizes are only checked when the commands are generated. Use `-f` again after larger changes to the project.

## Ignore files

`log_directory` leaves out anything matched by `prompt/.logignore`, which `init_prompt` creates. Git does the matching, so the syntax is exactly that of `.gitignore`.

- The file is found by searching upward from the logged directory.
- Patterns are relative to the directory containing `prompt/`, so `/dist` means the project's top-level `dist`.
- `-e <pattern>` adds a pattern and takes precedence over the file.
- `-x <file> ...` excludes exact files instead of patterns. It must come last, and paths are relative to the current directory.
- `-i <path>` uses another file instead.
- `-g` also applies the project's `.gitignore` files and your global Git ignore file. Generated commands use it. Without it, repeat any patterns you need, especially for secrets.
- With `-g`, a file that `.gitignore` re-includes with `!` is logged even if `prompt/.logignore` matches it.
- `.gitignore` files above the directory containing `prompt/` are not read.
- Nested repositories and submodules are skipped with a note. Log them separately. Patterns are then relative to the nested repository.

`log_files` ignores nothing.

## Needs

- Bash 4+, GNU Make
- `apply_changes`: `wl-paste`, `xclip`, `xsel` or `pbpaste`
- `init_prompt`: Git and Python 3 to generate the commands, otherwise it writes placeholders
- `prompt/prompt.sh`: `wl-copy`
- `log_directory`: Git, GNU coreutils for `--sort-top`, Python 3 for `--tree`

## Develop

See `AGENTS.md`.
