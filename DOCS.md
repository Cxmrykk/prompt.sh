# Documentation

New here? Start with the [README](README.md). This page has more examples, followed by every option.

**Examples**

- [Choose what to send](#choose-what-to-send)
- [Add more to the prompt](#add-more-to-the-prompt)
- [Print files without a prompt](#print-files-without-a-prompt)
- [Apply a reply](#apply-a-reply)
- [Go through cleanup commands](#go-through-cleanup-commands)

**Configuration**

- [Installation](#installation)
- [Requirements](#requirements)
- [Clipboard tools](#clipboard-tools)
- [`init_prompt`](#init_prompt)
- [`log_directory`](#log_directory)
- [`log_files`](#log_files)
- [`apply_changes`](#apply_changes)
- [Ignore files](#ignore-files)
- [Default templates](#default-templates)

# Examples

## Choose what to send

`init_prompt` scans your project and writes the commands for you. A generated `prompt/prompt.sh` looks like this:

```bash
#!/usr/bin/env bash

# Start in the prompt directory, so this can be run from anywhere.
cd "$(dirname "${BASH_SOURCE[0]}")" || exit 1

(
  set -e

  cd ..
  printf "# Source Code\n\n"
  # Excluded files over 150 KB. Comment out a line to include that file.
  XF=(
    src/data/cities.js  # 212.4 KB
    src/data/zones.js   # 313.5 KB
  )

  log_files package.json README.md
  log_directory -g src .css .js -x "${XF[@]}"
  log_directory -g tests .js

  cd prompt
  cat task.md

) | wl-copy
```

The last line depends on your system. See [Clipboard tools](#clipboard-tools).

It is a normal script, so edit it freely. Paths are relative to the project's main folder.

**Send less.** Comment out what the task doesn't need, or narrow it down:

```bash
log_files package.json
log_directory -g src/api .js
# log_directory -g tests .js
```

**Include a large file.** Comment out its line in the array:

```bash
XF=(
  # src/data/cities.js  # 212.4 KB
  src/data/zones.js     # 313.5 KB
)
```

**Leave out a group of files.** Use a pattern:

```bash
log_directory -g src .js -e '*.test.js' -e 'legacy/'
```

**Start over.** Preview the result, then replace the file:

```bash
init_prompt -n
init_prompt -f
```

## Add more to the prompt

Anything printed before `cd prompt` becomes part of the prompt.

Add a file overview by using `-t` on a directory:

```bash
log_directory -t -g src .css .js
```

Add your uncommitted changes:

```bash
printf '# Current changes\n\n```diff\n'
git diff
printf '```\n\n'
```

Check the size of the copied prompt in bytes. This uses the paste command for Wayland, so use `pbpaste` on macOS:

```bash
./prompt/prompt.sh
wl-paste | wc -c
```

## Print files without a prompt

`log_files` and `log_directory` print to the terminal and change nothing, so they are safe to try.

```bash
# Two files
log_files README.md Makefile

# All .js and .css files in src
log_directory src .js .css

# Largest files first
log_directory -s src .js

# Straight to the clipboard (pbcopy on macOS)
log_directory src .js | wl-copy
```

With `-t`, the output starts with a tree of the matching files:

```text
scripts/log_files
├── args.sh
├── main.sh
└── output.sh

0 directories, 3 files
```

## Apply a reply

`apply_changes` looks for code blocks with a file path. A typical reply looks like this:

~~~md
The date code now has its own file.

`src/app.js`:

```js
import { formatDate } from "./dates.js";

console.log(formatDate(new Date()));
```

`src/dates.js`:

```js
export const formatDate = (date) => date.toISOString().slice(0, 10);
```

## Cleanup

```bash
rm src/helpers.js
npm test
```
~~~

This overwrites `src/app.js`, creates `src/dates.js` and offers two cleanup commands.

Run it from the project's main folder, because paths are relative to where you are. See [How files are found](#how-files-are-found) for the exact rules.

## Go through cleanup commands

After the file changes, you can go through the commands one by one. Press one of these keys:

| Key | Action                                                              |
| --- | ------------------------------------------------------------------- |
| `r` | Run the command.                                                    |
| `a` | Run it and all remaining commands. Asks again if one of them fails. |
| `s` | Skip it.                                                            |
| `e` | Edit it. The result is shown again before it runs.                  |
| `q` | Quit without running the rest.                                      |

Commands are offered even if you decline the file changes. Press `CTRL+C` at a prompt to quit altogether.

# Configuration

## Installation

### With the installer

```bash
curl -fsSL https://raw.githubusercontent.com/Cxmrykk/prompt.sh/HEAD/install.sh | sh
```

It works on Linux and macOS, and does the following:

1. Downloads this repository to a temporary directory.
2. Looks for the [required tools](#requirements). If some are missing on Linux, it shows the command that installs them and asks before running it. It knows `apt-get`, `dnf`, `pacman`, `zypper`, `apk` and `xbps-install`.
3. Compiles the scripts and installs them to `~/.local/bin`.
4. Adds that directory to your `PATH` in the profile of your shell, if it isn't there yet. Bash, Zsh and Fish are recognized. Other shells use `~/.profile`.

These variables change what it does:

| Variable                   | Default            | Purpose                                      |
| -------------------------- | ------------------ | -------------------------------------------- |
| `PREFIX`                   | `~/.local`         | Base directory. Scripts go in its `bin`.     |
| `BINDIR`                   | `$PREFIX/bin`      | Exact directory for the scripts.             |
| `PROMPT_SH_REF`            | The default branch | Branch, tag or commit to install.            |
| `PROMPT_SH_NO_MODIFY_PATH` | `0`                | Set to `1` to leave your shell profile alone. |

Set them for `sh`, not for `curl`:

```bash
curl -fsSL https://raw.githubusercontent.com/Cxmrykk/prompt.sh/HEAD/install.sh | BINDIR="$HOME/bin" sh
```

To uninstall, delete the scripts. If the installer changed your shell profile, remove the lines below "Added by the prompt.sh installer" too.

```bash
rm ~/.local/bin/{init_prompt,apply_changes,log_files,log_directory}
```

### From a copy of the repository

Use this if you want to change the scripts or [templates](#default-templates). It needs Make.

| Command          | Action                                      |
| ---------------- | ------------------------------------------- |
| `make`           | Compile the scripts into `build/`.          |
| `make install`   | Compile and install.                        |
| `make uninstall` | Remove the installed scripts.               |
| `make clean`     | Delete `build/`.                            |
| `make help`      | List these commands.                        |

Scripts are installed to `~/.local/bin`. These variables change that:

| Variable  | Default         | Purpose                                         |
| --------- | --------------- | ----------------------------------------------- |
| `PREFIX`  | `~/.local`      | Base directory. Scripts go in its `bin`.        |
| `BINDIR`  | `$(PREFIX)/bin` | Exact directory for the scripts.                |
| `DESTDIR` | Empty           | Staging directory put before the path, for packaging. |

Use the same values to uninstall:

```bash
make install PREFIX=/some/dir
make uninstall PREFIX=/some/dir
```

## Requirements

You need Linux or macOS. All scripts use the first `bash` on your `PATH`, which must be version 3.2 or newer. The one that comes with macOS is fine.

| For                | You need                                                        |
| ------------------ | --------------------------------------------------------------- |
| `init_prompt`      | Git and Python 3. Without them, it writes placeholder commands. |
| `prompt/prompt.sh` | A [clipboard tool](#clipboard-tools)                            |
| `apply_changes`    | A [clipboard tool](#clipboard-tools)                            |
| `log_directory`    | Git. Also Python 3 for `--tree`.                                |

On macOS, Git and Python 3 are part of Apple's Command Line Tools:

```bash
xcode-select --install
```

Without Python 3, `log_directory` sorts paths alphabetically instead of listing directories first.

## Clipboard tools

The tool is chosen to match your system. If there are several, the first one that is installed is used:

| System  | Tools                                                               |
| ------- | ------------------------------------------------------------------- |
| macOS   | `pbcopy`, which is always there                                     |
| Wayland | `wl-copy` from `wl-clipboard`, then `xclip` or `xsel` with XWayland |
| X11     | `xclip`, then `xsel`                                                |

`apply_changes` checks this every time it runs. `init_prompt` checks it once and writes the result to the last line of `prompt/prompt.sh`. If you change systems later, run `init_prompt -f` or edit that line yourself:

| Tool       | Last line                          |
| ---------- | ---------------------------------- |
| `wl-copy`  | `) \| wl-copy`                     |
| `xclip`    | `) \| xclip -selection clipboard`  |
| `xsel`     | `) \| xsel --clipboard --input`    |
| `pbcopy`   | `) \| pbcopy`                      |

To always use another tool in new projects, change the [default template](#default-templates).

## `init_prompt`

```text
init_prompt [options]
```

| Option                  | Action                                                                |
| ----------------------- | --------------------------------------------------------------------- |
| `-m`, `--max-size <size>` | Set the size limit, such as `90000`, `50KB` or `2MB`. Default: 150KB. |
| `-n`, `--dry-run`       | Print the generated `prompt.sh` without writing anything.             |
| `-f`, `--force`         | Regenerate `prompt/prompt.sh`, discarding your edits to it.           |
| `-h`, `--help`          | Show the options.                                                     |

Run it from the top level of the project. It creates:

- `prompt/.logignore`: the [ignore file](#ignore-files).
- `prompt/prompt.sh`: the script that builds and copies the prompt.
- `prompt/task.md`: the response format for the model and your task.

Existing files are kept. Only `prompt/prompt.sh` can be replaced, using `-f`. If `.git/info/exclude` exists, `prompt` is added to it. This keeps the directory out of Git without changing `.gitignore`.

### What the generated commands include

- Files matched by `.gitignore` or `prompt/.logignore` are left out.
- Empty files and symlinks are left out.
- Files over the size limit are listed in the `XF` array.
- Binary files are listed there too if they share an extension with text files. Otherwise they are left out.
- Files in the project root or without an extension get `log_files` commands. Oversized ones are commented out.

Files and sizes are only checked when the commands are generated. Use `-f` again after larger changes to the project.

## `log_directory`

```text
log_directory [options] <directory> <extension> [extension ...] [-x [file ...]]
```

| Option                       | Action                                                        |
| ---------------------------- | ------------------------------------------------------------- |
| `-s`, `--sort-top`           | Print the largest files first.                                |
| `-t`, `--tree`               | Start with a tree of the matching files.                      |
| `-p`, `--full-path`          | Show absolute paths above the files.                          |
| `-g`, `--gitignore`          | Also apply `.gitignore` files and your global Git ignore file. |
| `-e`, `--exclude <pattern>`  | Leave out a `.gitignore` pattern. Can be repeated.            |
| `-i`, `--ignore-file <path>` | Use this file instead of `prompt/.logignore`.                 |
| `-x`, `--exclude-files`      | Leave out the exact files that follow. Must come last.        |

Run it without arguments to see the options.

- Subdirectories are always included.
- An extension is simply the end of a file name, so `.test.js` and `Dockerfile` work too.
- Extensions may contain wildcards. Quote them, as in `'.[jt]s'`.
- Paths after `-x` are relative to the current directory. Files that don't exist are ignored.
- Nested repositories and submodules are skipped with a note. Log them separately.

## `log_files`

```text
log_files [options] <file> [file ...]
```

| Option              | Action                                                  |
| ------------------- | ------------------------------------------------------- |
| `-p`, `--full-path` | Show absolute paths above the files.                    |
| `--`                | Treat everything after this as a file name.             |

It ignores nothing, so a file you name is always printed. Missing or unreadable files are skipped with a warning.

## `apply_changes`

It has no options. It reads the clipboard, shows what it found and asks before each step.

### How files are found

A code block is written to a file if its path is in one of these places:

- In backticks above the block, such as `` `src/app.js`: `` or a heading. The closest one counts.
- In a comment on the first line of the block, such as `// src/app.js`. After a shebang, the second line works too.

Some details to know:

- Each block replaces the whole file. Partial snippets with a path would overwrite it too.
- A first-line comment with only a path is removed from the saved file.
- If a path appears more than once, only the last block is used.
- Absolute paths and `~` are allowed. Paths containing `../` are rejected.
- Paths can't contain spaces.
- Names without an extension need a directory, as in `bin/deploy`, unless they are common ones like `Makefile`.
- Blocks with only a path and no content are skipped with a note.
- A block ends at a fence with exactly as many backticks as the one that opened it. A file that contains code blocks itself, such as Markdown, needs a longer outer fence.
- Missing directories are created. New files are not executable, so scripts may need `chmod +x`.

### How cleanup commands are found

The generated `prompt/task.md` asks the model to end with a "Cleanup" section if there are commands to run.

- Commands are `bash`, `sh`, `shell` or `zsh` code blocks without a path.
- They must come after the last file or be under a "Cleanup" heading.
- Multi-line commands, such as loops, are kept together.

### How cleanup commands run

- They run in Bash, starting in the current directory.
- Directory changes and variables carry over to later commands.
- If a command fails, you see its exit status and can continue with the next one.
- If a command calls `exit`, the cleanup ends early.
- Editing a multi-line command opens `$VISUAL` or `$EDITOR`. If neither is set, `nano`, `vim` or `vi` is used. In Bash 3.2, such as on macOS, this goes for all commands.

## Ignore files

`log_directory` leaves out anything matched by `prompt/.logignore`. Git does the matching, so the syntax is exactly that of `.gitignore`:

```gitignore
# A directory anywhere in the project
node_modules/

# Only the top-level dist
/dist/

# A file type, with one exception
*.json
!package.json
```

By default, it covers `prompt/`, common dependencies, build output, lock files and `.env` files.

### Where patterns apply

- The file is found by searching upward from the logged directory.
- Patterns are relative to the directory containing `prompt/`.
- Inside a nested repository, patterns are relative to that repository instead.

### Using `.gitignore` too

Generated commands use `-g`, which also applies your `.gitignore` files. Without `-g`, repeat any patterns you need in `prompt/.logignore`, especially for secrets.

`.gitignore` files above the directory containing `prompt/` are not read.

### Which pattern wins

If patterns disagree, the first match in this order decides:

1. `-e` patterns
2. `.gitignore` files, with `-g`
3. `prompt/.logignore`, or the file given with `-i`

So a file that `.gitignore` re-includes with `!` is logged even if `prompt/.logignore` matches it. You can also use `-e` to bring files back for one command:

```bash
log_directory -g src .js -e '!*.min.js'
```

As in Git, this can't bring back a file whose whole directory is ignored.

Files given with `-x` are always left out.

## Default templates

To change what `init_prompt` creates in every new project, edit these files in a [copy of this repository](#from-a-copy-of-the-repository):

| Template                                 | Becomes             |
| ---------------------------------------- | ------------------- |
| `scripts/init_prompt/prompt.template.sh` | `prompt/prompt.sh`  |
| `scripts/init_prompt/task.template`      | `prompt/task.md`    |
| `scripts/init_prompt/logignore.template` | `prompt/.logignore` |

In `prompt.template.sh`, keep the `# @commands` line, because the generated commands go there. `@clipboard` is replaced by the copy command for your system. Put your own command there to always use that instead.

Then run `make install`. Existing projects are not changed.
