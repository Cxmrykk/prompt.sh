# Documentation

New here? Start with the [README](README.md). This page has more examples, followed by every option.

**Examples**

- [Choose what to send](#choose-what-to-send)
- [Let an agent choose the files](#let-an-agent-choose-the-files)
- [Send part of a large file](#send-part-of-a-large-file)
- [Add more to the prompt](#add-more-to-the-prompt)
- [Check the prompt](#check-the-prompt)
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
- [`log_tree`](#log_tree)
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
  log_directory src .css .js -x "${XF[@]}"
  log_directory tests .js

  cd prompt
  cat prompt.md

) | ${COPY:-wl-copy}
```

The last line depends on your system. See [Clipboard tools](#clipboard-tools).

It is a normal script, so edit it freely. Paths are relative to the project's main folder.

**Send less.** Comment out what the task doesn't need, or narrow it down:

```bash
log_files package.json
log_directory src/api .js
# log_directory tests .js
```

**Include a large file.** Comment out its line in the array:

```bash
XF=(
  # src/data/cities.js  # 212.4 KB
  src/data/zones.js     # 313.5 KB
)
```

You can also [send only part of it](#send-part-of-a-large-file).

**Leave out a group of files.** Use a pattern:

```bash
log_directory src .js -e '*.test.js' -e 'legacy/'
```

To leave them out of every command, add the pattern to the [ignore file](#ignore-files) instead.

**Start over.** Preview the result, then replace the file:

```bash
init_prompt -n
init_prompt -r prompt.sh
```

## Let an agent choose the files

In a large project, a coding agent can find out what a task needs and write `prompt/prompt.sh` for you. A larger model in a chat then solves the task.

Set this up once:

```bash
init_prompt -a
```

It also works if you already have a `prompt/` folder, and leaves your existing files alone. If that folder is from an older version, [update it](#updating-an-older-prompt-folder) first.

Then, for each task:

1. Describe the task in `prompt/prompt.md`, as usual.
2. Run `./prompt/agent.sh`. This copies a prompt for the agent.
3. Paste it into an agent that runs on your computer, in the project's main folder.
4. When the agent is done, review `prompt/prompt.sh` and run it.

The agent gets the options of the `log_` commands, a tree of your project without ignored files, and the instructions in `prompt/agent.md`. It reads the task from `prompt/prompt.md` itself.

It works on the task to see which code matters, and then changes two things:

- `prompt/prompt.sh` prints the files it chose. The previous version is kept as a backup, such as `prompt/prompt.261230-1415.sh`.
- `prompt/SUMMARY.md` gets a new entry that says what was included and found. This file is for you, and is not part of the prompt.

Each entry in the summary starts with a top-level heading:

```md
# 261230-1415: Fix date parsing
```

The timestamp is that of the backup made at the same time, which is the script that was replaced. You can still run a backup, but it prints your current `prompt.md`. Delete old backups whenever you like.

**Change the size of the prompt.** The agent uses at most 500,000 characters, which is very roughly 125,000 to 165,000 tokens. This is a limit, so a small task should still get a small prompt. To change it, edit the number at the end of `prompt/agent.md`:

```md
# Target

**500,000 characters or less**
```

**Look for a warning.** If the agent can't fit everything that matters within the limit, it adds a comment above the commands in `prompt/prompt.sh`:

```bash
# WARNING: Not all relevant code fits in the target size.
# Left out: src/api/legacy.js, most of src/data/zones.js
```

The comment is not part of the prompt. If you see one, consider raising the limit or splitting up the task.

The agent is told not to change anything else in your project, but nothing enforces that. Use the permission settings of your agent if you need to be sure.

An agent that works on a clone of your repository, such as one in the cloud, doesn't have the `prompt/` folder, because it is kept out of Git.

## Send part of a large file

Keep the file in the `XF` array, so that it isn't sent in full, and log the lines that matter:

```bash
log_directory src .css .js -x "${XF[@]}"
log_files -l 1-3,120-122 src/data/cities.js
```

The prompt then contains the total number of lines and a labelled block for each range:

~~~md
`src/data/cities.js` (9120 lines):

Lines 1-3:

```js
import { createCity } from "../city.js";

export const cities = [
```

Lines 120-122:

```js
  createCity("Lisbon", 38.72, -9.14),
  createCity("Ljubljana", 46.06, 14.51),
  createCity("Lodz", 51.76, 19.46),
```
~~~

To find the right lines, search the file with line numbers:

```bash
grep -n 'Lisbon' src/data/cities.js
```

The model can't return a file that it has only seen in part, so the generated `prompt/prompt.md` asks for [edits](#edits) instead:

~~~md
`src/data/cities.js`:

```js
<<<<<<< SEARCH
  createCity("Lodz", 51.76, 19.46),
=======
  createCity("Łódź", 51.76, 19.46),
>>>>>>> REPLACE
```
~~~

## Add more to the prompt

Anything printed before `cd prompt` becomes part of the prompt.

Add a file overview:

```bash
log_tree .
```

Add your uncommitted changes:

```bash
printf '# Current changes\n\n```diff\n'
git diff
printf '```\n\n'
```

## Check the prompt

Set `COPY` to send the prompt to another command, which leaves your clipboard alone:

```bash
# Count the characters
COPY="wc -m" ./prompt/prompt.sh

# Read it
COPY=less ./prompt/prompt.sh
```

This works for `prompt/agent.sh` too.

## Print files without a prompt

The `log_` commands print to the terminal and change nothing, so they are safe to try.

```bash
# Two files
log_files README.md Makefile

# The first 20 lines of a file
log_files -l 1-20 README.md

# All .js and .css files in src
log_directory src .js .css

# Largest files first
log_directory -s src .js

# Only the names and sizes of the files
log_tree -s src

# Straight to the clipboard (pbcopy on macOS)
log_directory src .js | wl-copy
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

A block can also change some lines of a file and leave the rest alone. See [Edits](#edits).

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
rm ~/.local/bin/{init_prompt,apply_changes,log_files,log_directory,log_tree}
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
| `prompt/agent.sh`  | A [clipboard tool](#clipboard-tools), Git and Python 3          |
| `apply_changes`    | A [clipboard tool](#clipboard-tools)                            |
| `log_directory`    | Git                                                             |
| `log_tree`         | Git and Python 3                                                |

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

`apply_changes` checks this every time it runs. `init_prompt` checks it once and writes the result to the last line of `prompt/prompt.sh`, and of `prompt/agent.sh` if you use `-a`. If you change systems later, run `init_prompt -r prompt.sh` (and add `-r agent.sh` if you have that file) or edit that line yourself:

| Tool       | Last line                                  |
| ---------- | ------------------------------------------ |
| `wl-copy`  | `) \| ${COPY:-wl-copy}`                    |
| `xclip`    | `) \| ${COPY:-xclip -selection clipboard}` |
| `xsel`     | `) \| ${COPY:-xsel --clipboard --input}`   |
| `pbcopy`   | `) \| ${COPY:-pbcopy}`                     |

The `COPY` variable replaces the tool for a single run. See [Check the prompt](#check-the-prompt).

To always use another tool in new projects, change the [default template](#default-templates).

## `init_prompt`

```text
init_prompt [options]
```

| Option                  | Action                                                                |
| ----------------------- | --------------------------------------------------------------------- |
| `-a`, `--agent`         | Also create the files that [let an agent choose the files](#let-an-agent-choose-the-files). |
| `-r`, `--reset <file>`  | [Generate only this file again](#resetting-files), after making a backup. Can be repeated. |
| `-m`, `--max-size <size>` | Set the size limit, such as `90000`, `50KB` or `2MB`. Default: 150KB. |
| `-n`, `--dry-run`       | Print the generated `prompt.sh`, or the files given with `-r`, without writing anything. |
| `-h`, `--help`          | Show the options.                                                     |

Run it from the top level of the project. It creates:

- `prompt/.logignore`: the [ignore file](#ignore-files), with a copy of your `.gitignore` patterns.
- `prompt/prompt.sh`: the script that builds and copies the prompt.
- `prompt/prompt.md`: the response format for the model and your task.

With `-a`, it also creates:

- `prompt/agent.sh`: the script that builds and copies the prompt for the agent.
- `prompt/agent.md`: the instructions for the agent, with the target size.

Existing files are kept, unless you reset them. If `.git/info/exclude` exists, `prompt` is added to it. This keeps the directory out of Git without changing `.gitignore`.

### Resetting files

Use `-r` to generate files again:

```bash
# Copy the current .gitignore patterns
init_prompt -r .logignore

# Two files at once
init_prompt -r .logignore -r prompt.sh
```

| Name                                | Resets                                                  |
| ----------------------------------- | ------------------------------------------------------- |
| `.logignore`                        | The ignore file. [Your own patterns](#your-own-patterns) are kept. |
| `prompt.sh`, `prompt.md`            | That file.                                              |
| `agent.sh`, `agent.md`              | That file.                                              |
| `agent`                             | Both agent files.                                       |
| `all`                               | All of the above, but the agent files only if you have them. |

- Other files are left alone.
- A file that changes is backed up first, such as to `prompt/prompt.261230-1415.md` or `prompt/.logignore.261230-1415`. Delete backups whenever you like.
- Resetting `prompt.md` removes your task, and resetting `agent.md` restores the default target size. You can find the old text in the backup.
- `.logignore` always goes first, so a new `prompt.sh` is based on the new patterns.
- A file that doesn't exist yet is created.

### What the generated commands include

- Files matched by `prompt/.logignore` are left out.
- Empty files and symlinks are left out.
- Files over the size limit are listed in the `XF` array.
- Binary files are listed there too if they share an extension with text files. Otherwise they are left out.
- Files in the project root or without an extension get `log_files` commands. Oversized ones are commented out.

Files and sizes are only checked when the commands are generated. Use `-r prompt.sh` after larger changes to the project.

### Updating an older `prompt/` folder

In older versions, the log commands had a `-g` option that applied `.gitignore`. It was replaced by the copy in `prompt/.logignore`, so reset both files:

```bash
init_prompt -r .logignore -r prompt.sh
```

This replaces your edits to them. If you had added patterns to `.logignore`, copy them from the backup to the [end of the new file](#your-own-patterns).

If you have the agent files, reset those too:

```bash
init_prompt -r agent
```

If you still have a `prompt/task.md`, which is what `prompt/prompt.md` used to be called, rename it before you reset anything:

```bash
mv prompt/task.md prompt/prompt.md
```

If your `prompt.md` doesn't mention `SEARCH` and `REPLACE`, it can't ask for [edits](#edits) yet. Run `init_prompt -r prompt.md` and copy your task over from the backup.

## `log_directory`

```text
log_directory [options] <directory> <extension> [extension ...] [-x [file ...]]
```

| Option                       | Action                                                        |
| ---------------------------- | ------------------------------------------------------------- |
| `-s`, `--sort-top`           | Print the largest files first.                                |
| `-p`, `--full-path`          | Show absolute paths above the files.                          |
| `-e`, `--exclude <pattern>`  | Leave out a `.gitignore` pattern. Can be repeated.            |
| `-i`, `--ignore-file <path>` | Use this file instead of `prompt/.logignore`.                 |
| `--usage`                    | Show the options as a Markdown code block, for use in a prompt. |
| `-h`, `--help`               | Show the options.                                             |
| `-x`, `--exclude-files`      | Leave out the exact files that follow. Must come last.        |

- Subdirectories are always included.
- Files matched by the [ignore file](#ignore-files) are left out.
- An extension is simply the end of a file name, so `.test.js` and `Dockerfile` work too.
- Extensions may contain wildcards. Quote them, as in `'.[jt]s'`.
- Paths after `-x` are relative to the current directory. Files that don't exist are ignored.
- Nested repositories and submodules are skipped with a note. Log them separately.
- Files that contain code blocks get a different [code fence](#code-fences).

## `log_files`

```text
log_files [options] <file> [file ...]
```

| Option                | Action                                                  |
| --------------------- | ------------------------------------------------------- |
| `-p`, `--full-path`   | Show absolute paths above the files.                    |
| `-l`, `--lines <list>` | Print only these lines. Allows one file only.          |
| `--usage`             | Show the options as a Markdown code block, for use in a prompt. |
| `-h`, `--help`        | Show the options.                                       |
| `--`                  | Treat everything after this as a file name.             |

It ignores nothing, so a file you name is always printed. Missing or unreadable files are skipped with a warning.

### Choosing lines

The list for `-l` has one or more of these forms, separated by commas:

| Form    | Meaning                   |
| ------- | ------------------------- |
| `282`   | Line 282                  |
| `1-100` | Lines 1 to 100, inclusive |
| `400-`  | Line 400 to the end       |

- Lines start at 1. A range without a start, such as `-30`, is an error. Use `1-30` instead.
- Lines are always printed in the order of the file. Ranges that overlap or touch are joined.
- Ranges stop at the end of the file. If none of the lines exist, you get a warning and no output.
- The labels show the lines that were actually printed.

### Code fences

`log_files` and `log_directory` choose the fence around each block by looking at its contents, so that code blocks inside a file don't end the outer one:

| The contents have                       | Fence                                      |
| --------------------------------------- | ------------------------------------------ |
| No three backticks in a row             | Three backticks                            |
| Three backticks in a row                | Three tildes (`~~~`)                       |
| Both that and three or more tildes in a row | One tilde more than the longest run of them |

With `-l`, this is decided for each range separately.

## `log_tree`

```text
log_tree [options] <directory> [extension ...]
```

| Option                       | Action                                                        |
| ---------------------------- | ------------------------------------------------------------- |
| `-s`, `--size`               | Show the size of each file in bytes.                          |
| `-e`, `--exclude <pattern>`  | Leave out a `.gitignore` pattern. Can be repeated.            |
| `-i`, `--ignore-file <path>` | Use this file instead of `prompt/.logignore`.                 |
| `--usage`                    | Show the options as a Markdown code block, for use in a prompt. |
| `-h`, `--help`               | Show the options.                                             |

It finds files in the same way as `log_directory`, but without an extension it lists all of them, including binary files. The output of `log_tree -s src` looks like this, inside a code block:

```text
src
├── api
│   └── client.js (2,310)
└── app.js (1,204)

1 directory, 2 files, 3,514 bytes
```

## `apply_changes`

It has no options. It reads the clipboard, shows what it found and asks before each step.

### How files are found

A code block belongs to a file if its path is in one of these places:

- In backticks above the block, such as `` `src/app.js`: `` or a heading. The closest one counts.
- In a comment on the first line of the block, such as `// src/app.js`. After a shebang, the second line works too.

Some details to know:

- A block replaces the whole file, unless it contains [edits](#edits). Other partial snippets with a path would overwrite the file too.
- A first-line comment with only a path is removed from the saved file.
- If a path has more than one full block, only the last one is used.
- Absolute paths and `~` are allowed. Paths containing `../` are rejected.
- Paths can't contain spaces.
- Names without an extension need a directory, as in `bin/deploy`, unless they are common ones like `Makefile`.
- Blocks with only a path and no content are skipped with a note.
- A fence is made of three or more backticks or tildes. A block ends at a fence with the same character, and exactly as many of them, as the one that opened it. A file that contains code blocks itself, such as Markdown, needs an outer fence that is longer or uses the other character.
- Missing directories are created. New files are not executable, so scripts may need `chmod +x`.

### Edits

A block with a path contains edits if its first line is `<<<<<<< SEARCH`. A path comment above that line is fine. Everything outside the edits stays as it is:

~~~md
`src/app.js`:

```js
<<<<<<< SEARCH
import { formatDate } from "./dates.js";
=======
import { formatDate, parseDate } from "./dates.js";
>>>>>>> REPLACE

<<<<<<< SEARCH
const legacyMode = true;
=======
>>>>>>> REPLACE
```
~~~

The first edit replaces a line and the second one deletes a line. They are listed separately before you are asked:

```text
Files to EDIT:
  - src/app.js (2 edits)
```

How they are applied:

- The search text is compared as whole lines, including spaces and tabs. It must occur exactly once in the file.
- Every edit is matched against the original file, not the result of earlier edits.
- An empty replacement deletes the lines.
- Several blocks with edits for the same file are combined.
- The file keeps its line endings, and stays with or without a newline at the end.
- Any existing file can be edited, even if it was sent in full or not at all.

If anything is wrong with one of the edits, the whole file is left alone and you see the reason. Other files can still be applied. These are the possible problems:

- The file doesn't exist.
- A search text is empty, isn't found or is found more than once.
- Two edits overlap.
- A `<<<<<<< SEARCH`, `=======` or `>>>>>>> REPLACE` line is missing or in the wrong place. This also means that such lines can't be part of the text itself, so a file needs a full block to change them.
- There is text between the edits. Blank lines are fine.
- The reply has both edits and a full block for the file.

Edits without a path are skipped with a note.

### Copied excerpts

A model may repeat parts of a file that you sent with `log_files -l`. To keep those from replacing the whole file, a block is skipped with a note if the last line of text above it is a label such as `Lines 1-3:` or `Line 282:`. This applies to any block, even one with edits or commands.

### How cleanup commands are found

The generated `prompt/prompt.md` asks the model to end with a "Cleanup" section if there are commands to run.

- Commands are `bash`, `sh`, `shell` or `zsh` code blocks without a path.
- They must come after the last file, including files with edits, or be under a "Cleanup" heading.
- Multi-line commands, such as loops, are kept together.

### How cleanup commands run

- They run in Bash, starting in the current directory.
- Directory changes and variables carry over to later commands.
- If a command fails, you see its exit status and can continue with the next one.
- If a command calls `exit`, the cleanup ends early.
- Editing a multi-line command opens `$VISUAL` or `$EDITOR`. If neither is set, `nano`, `vim` or `vi` is used. In Bash 3.2, such as on macOS, this goes for all commands.

## Ignore files

`log_directory` and `log_tree` leave out anything matched by `prompt/.logignore`. Git does the matching, so the syntax is exactly that of `.gitignore`:

```gitignore
# A directory anywhere in the project
node_modules/

# Only the top-level dist
/dist/

# A file type, with one exception
*.json
!package.json
```

### What it contains

`init_prompt` puts these patterns in the file, in this order:

1. Common dependencies, build output, lock files and `.env` files.
2. A copy of your `.gitignore`.
3. A copy of the `.gitignore` files in subdirectories. Their patterns are rewritten to work from the project root, so `/out` in `web/.gitignore` becomes `/web/out`.
4. The `prompt/` directory.
5. [Your own patterns](#your-own-patterns).

The log commands never read `.gitignore` themselves. After you change it, copy it again:

```bash
init_prompt -r .logignore
```

These are not copied:

- Your global Git ignore file and `.git/info/exclude`.
- `.gitignore` files above the directory containing `prompt/`.
- `.gitignore` files in nested repositories and submodules. Run `init_prompt` inside those to give them their own ignore file.
- `.gitignore` files in subdirectories, if Git is not installed.

### Your own patterns

Add these to the end of the file, below the line that says "Your own patterns". Everything below that line is kept when you reset the file, while changes above it are lost.

Use `!` to bring back something that a pattern above it leaves out:

```gitignore
docs/drafts/
!package-lock.json
```

### Where patterns apply

- The file is found by searching upward from the given directory.
- Patterns are relative to the directory containing `prompt/`.
- Inside a nested repository without its own `prompt/`, patterns are relative to that repository instead.

### Which pattern wins

If patterns in the file disagree, the last match decides. Patterns given with `-e` go before the whole file, so you can use them to bring files back for one command:

```bash
log_directory src .js -e '!*.min.js'
```

As in Git, a pattern can't bring back a file whose whole directory is ignored.

Files given with `-x` are always left out.

## Default templates

To change what `init_prompt` creates in every new project, edit these files in a [copy of this repository](#from-a-copy-of-the-repository):

| Template                                 | Becomes             |
| ---------------------------------------- | ------------------- |
| `scripts/init_prompt/prompt.template.sh` | `prompt/prompt.sh`  |
| `scripts/init_prompt/prompt.template`    | `prompt/prompt.md`  |
| `scripts/init_prompt/logignore.template` | `prompt/.logignore` |
| `scripts/init_prompt/agent.template.sh`  | `prompt/agent.sh`   |
| `scripts/init_prompt/agent.template`     | `prompt/agent.md`   |

Some lines are placeholders, so keep those:

- `# @commands` in `prompt.template.sh` is replaced by the generated commands.
- `@clipboard` in both scripts is replaced by the copy command for your system. Put your own command there to always use that instead.
- `# @gitignore` in `logignore.template` is replaced by the patterns from your `.gitignore` files.
- `# @own_patterns` in `logignore.template` is replaced by the line that marks your own patterns, and any patterns below it.

Then run `make install`. Existing projects are not changed, unless you [reset their files](#resetting-files).
