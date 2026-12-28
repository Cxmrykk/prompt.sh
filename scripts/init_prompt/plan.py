"""Print the log_files and log_directory commands that cover a project.

Reads NUL-separated paths, relative to the current directory, from stdin.

Each top-level directory gets one recursive log_directory command. Oversized
and binary files that such a command would pick up are listed in a Bash array,
which is passed to --exclude-files.

Files that log_directory cannot select, because they are in the project root or
have no extension, are named in log_files commands. Oversized ones are
commented out, binary ones are left out.

Usage: plan.py <max size in bytes>
"""
import collections
import os
import re
import shlex
import sys

INDENT = "  "
MAX_WIDTH = 100
SAMPLE_SIZE = 65536
ARRAY_NAME = "XF"

OK = "ok"
LARGE = "large"
BINARY = "binary"

EXTENSION_RE = re.compile(r"\.[A-Za-z0-9_+-]+")
CONTROL_RE = re.compile(r"[\x00-\x1f\x7f]")

File = collections.namedtuple("File", "path extension size status")


def sort_key(text):
    return (text.lower(), text)


def note(message):
    print(f"Note: {message}", file=sys.stderr)


def format_size(size):
    value = size / 1024
    for unit in ("KB", "MB"):
        if value < 1024:
            return f"{round(value, 1):g} {unit}"
        value /= 1024
    return f"{round(value, 1):g} GB"


def get_extension(path):
    """Return the extension, or "" if log_directory cannot select by it."""
    extension = os.path.splitext(os.path.basename(path))[1]
    return extension if EXTENSION_RE.fullmatch(extension) else ""


def is_binary(path):
    """Unreadable files count as binary, since they cannot be logged either."""
    try:
        with open(path, "rb") as f:
            return b"\0" in f.read(SAMPLE_SIZE)
    except OSError:
        return True


def load_file(path, max_size):
    """Return a File, or None for symlinks, special files and empty files."""
    if os.path.islink(path) or not os.path.isfile(path):
        return None

    size = os.path.getsize(path)
    if size == 0:
        return None

    if is_binary(path):
        status = BINARY
    elif size > max_size:
        status = LARGE
    else:
        status = OK
    return File(path, get_extension(path), size, status)


def load_files(paths, max_size):
    """Return the files worth considering, sorted by path."""
    files = []
    for path in paths:
        # A line break in a name could escape from a commented command
        if CONTROL_RE.search(path):
            note(f"Skipped {path!r} because of control characters in its path.")
            continue

        # Git lists a nested repository as a single entry with a trailing slash
        if path.endswith("/"):
            note(f"Skipped nested repository '{path}'. Log it separately if needed.")
            continue

        file = load_file(path, max_size)
        if file is not None:
            files.append(file)
    return sorted(files, key=lambda f: sort_key(f.path))


def group_by_directory(files):
    """Map each top-level directory to its files, with "" for the root."""
    groups = collections.defaultdict(list)
    for f in files:
        directory, slash, _ = f.path.partition("/")
        groups[directory if slash else ""].append(f)
    return groups


def quote_path(path):
    # Keep names with a leading dash from being read as options
    if path.startswith("-"):
        path = "./" + path
    return shlex.quote(path)


def format_command(words):
    """Return the lines of a command, wrapped with backslashes if it is long."""
    lines = []
    line = INDENT + words[0]
    for word in words[1:]:
        if len(line) + len(word) + 3 > MAX_WIDTH:
            lines.append(line + " \\")
            line = INDENT * 2 + word
        else:
            line += " " + word
    lines.append(line)
    return lines


def format_array(files, max_size):
    """Return the lines that declare the array of excluded files."""
    names = [quote_path(f.path) for f in files]
    width = max(len(name) for name in names)

    lines = [
        f"{INDENT}# Excluded files over {format_size(max_size)}."
        " Comment out a line to include that file.",
        f"{INDENT}{ARRAY_NAME}=(",
    ]
    for name, f in zip(names, files):
        reason = "binary" if f.status == BINARY else format_size(f.size)
        lines.append(f"{INDENT * 2}{name.ljust(width)}  # {reason}")
    lines.append(f"{INDENT})")
    return lines


def plan_files(files):
    """Log the given files by name, with the oversized ones commented out."""
    lines = []

    accepted = [quote_path(f.path) for f in files if f.status == OK]
    if accepted:
        lines += format_command(["log_files"] + accepted)

    for f in files:
        if f.status == LARGE:
            lines.append(
                f"{INDENT}# log_files {quote_path(f.path)}  # {format_size(f.size)}"
            )
    return lines


def plan_directory(directory, files):
    """Log a directory by extension.

    Returns the command lines and the files that must be excluded from it.
    """
    # Extensions used only by binary files are not requested at all
    extensions = {f.extension for f in files if f.extension and f.status != BINARY}
    if not extensions:
        return [], []

    excluded = [f for f in files if f.extension in extensions and f.status != OK]
    words = ["log_directory", "-g", quote_path(directory)]
    words += sorted(extensions, key=sort_key)
    if excluded:
        words.append(f'-x "${{{ARRAY_NAME}[@]}}"')
    return format_command(words), excluded


def plan_project(files, max_size):
    groups = group_by_directory(files)
    lines = plan_files(groups.pop("", []))
    excluded = []

    for directory in sorted(groups, key=sort_key):
        group = groups[directory]
        lines += plan_files([f for f in group if not f.extension])
        directory_lines, directory_excluded = plan_directory(directory, group)
        lines += directory_lines
        excluded += directory_excluded

    if excluded:
        lines = format_array(excluded, max_size) + [""] + lines
    return lines


def print_notes(files, max_size):
    statuses = collections.Counter(f.status for f in files)
    if statuses[LARGE]:
        note(f"Excluded {statuses[LARGE]} file(s) over {format_size(max_size)}.")
    if statuses[BINARY]:
        note(f"Excluded {statuses[BINARY]} binary or unreadable file(s).")


def main():
    max_size = int(sys.argv[1])
    paths = [os.fsdecode(p) for p in sys.stdin.buffer.read().split(b"\0") if p]

    files = load_files(paths, max_size)
    lines = plan_project(files, max_size)
    print_notes(files, max_size)

    if lines:
        sys.stdout.buffer.write(os.fsencode("\n".join(lines) + "\n"))


if __name__ == "__main__":
    main()
