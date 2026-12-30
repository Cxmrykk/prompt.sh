# `prompt.sh`

Small Bash tools for prompt engineering and code management with any AI chat. aka glorified copy and paste.

1. Your code and your task are copied as one prompt.
2. You paste the prompt into a chat and copy the reply.
3. The files in the reply are saved to your project. You are asked first.

It generates a `/prompt` folder in your source code dir containing everything you need (`## Quick Start`).

## Install

On Linux or macOS, run this in a terminal:

```bash
curl -fsSL https://raw.githubusercontent.com/Cxmrykk/prompt.sh/HEAD/install.sh | sh
```

The installer checks what your system has and tells you if anything is missing. The commands go to `~/.local/bin`, which is added to your `PATH` if needed.

To update, run the same command again. See [Installation](DOCS.md#installation) for other options.

## Quick start

In this example, we split up a file in a small JavaScript project.

### 1. Set up your project

Do this once, in the main folder of your project:

```bash
init_prompt
```

![Terminal: init_prompt creates the files in the prompt folder](images/init_prompt.svg)

You now have a `prompt/` folder:

| File         | What it does                                     |
| ------------ | ------------------------------------------------ |
| `prompt.md`  | Says what you want. Edit this for each task.     |
| `prompt.sh`  | Picks which files to send, then copies it all.   |
| `.logignore` | Lists files to leave out.                        |

In a Git project, this folder is kept out of your commits.

### 2. Describe your task

Open `prompt/prompt.md` and replace the placeholder at the end. Keep the "Response Format" part above it.

```md
# Task

Move the date code from `src/helpers.js` to a new file, `src/dates.js`.
```

> Do we _need_ the `# Response Format` block?

Not necessarily. The LLM usually infers the output format from the code block structure alone.

**However, it is still recommended to keep it when:**
- using `apply_changes` to replace files
- specifying partial files with `log_files` in `prompt.sh`, which are costly to edit by hand.

### 3. Copy the prompt

```bash
./prompt/prompt.sh
```

It prints nothing when it works. Your code and task are now on the clipboard, so paste them into your AI chat.

> Is your project too large to send all of it?

A coding agent can pick the files for each task. See [Let an agent choose the files](DOCS.md#let-an-agent-choose-the-files).

### 4. Apply the reply

Copy the **whole reply** with the chat's copy button. Then, in the main folder of your project, run:

```bash
apply_changes
```

You see which files will change. Type `y` to save them, or `n` to leave them alone.

![Terminal: apply_changes lists the files, asks, then saves them](images/apply_changes.svg)

Sometimes the reply also has commands to run, such as deleting an old file. You decide on each one:

![Terminal: one cleanup command is run and another is skipped](images/cleanup.svg)

Press `r` to run, `s` to skip, `e` to edit or `q` to quit. Press `a` to run all that are left.

That's it. For your next task, go back to step 2.

## Commands

| Command         | What it does                                            |
| --------------- | ------------------------------------------------------- |
| `init_prompt`   | Sets up the `prompt/` folder.                           |
| `apply_changes` | Saves the files and edits from a copied reply.          |
| `log_files`     | Prints the files you name, or some lines of one, as Markdown. |
| `log_directory` | Prints the files in a folder as Markdown.               |
| `log_tree`      | Prints a tree of the files in a folder.                 |

`prompt.sh` uses the `log_` commands to build your prompt. For files that are too large to send, see [Send part of a large file](DOCS.md#send-part-of-a-large-file).

## Uninstall

```bash
rm ~/.local/bin/{init_prompt,apply_changes,log_files,log_directory,log_tree}
```

## More

- [DOCS.md](DOCS.md): more examples and every option.
- [AGENTS.md](AGENTS.md): how to work on this project's code.
