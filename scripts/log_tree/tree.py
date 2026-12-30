"""Render file paths as a tree.

Reads NUL-separated paths, relative to the root directory, from stdin.

Usage: tree.py <root directory> <show sizes: true or false>
"""
import os
import sys


def decode(raw):
    return raw.decode("utf-8", "surrogateescape")


def build_tree(paths):
    """Return nested dicts, in which each file name maps to its path."""
    tree = {}
    for path in paths:
        *directories, name = path.split("/")
        node = tree
        for directory in directories:
            node = node.setdefault(directory, {})
        node[name] = path
    return tree


def sort_key(item):
    """Sort directories before files, and ignore case."""
    name, child = item
    return (not isinstance(child, dict), name.lower(), name)


def count_directories(node):
    children = [child for child in node.values() if isinstance(child, dict)]
    return len(children) + sum(count_directories(child) for child in children)


def format_tree(node, sizes, prefix=""):
    """Return the lines of a tree. Sizes are left out if there are none."""
    lines = []
    items = sorted(node.items(), key=sort_key)
    for index, (name, child) in enumerate(items):
        is_last = index == len(items) - 1
        line = prefix + ("└── " if is_last else "├── ") + name
        if isinstance(child, dict):
            lines.append(line)
            child_prefix = prefix + ("    " if is_last else "│   ")
            lines += format_tree(child, sizes, child_prefix)
        else:
            lines.append(f"{line} ({sizes[child]:,})" if sizes else line)
    return lines


def format_count(count, singular, plural):
    return f"{count:,} {singular if count == 1 else plural}"


def main():
    root = sys.argv[1]
    show_sizes = sys.argv[2] == "true"
    raw_paths = [p for p in sys.stdin.buffer.read().split(b"\0") if p]

    sizes = {}
    if show_sizes:
        raw_root = os.fsencode(root)
        for raw in raw_paths:
            sizes[decode(raw)] = os.path.getsize(os.path.join(raw_root, raw))

    tree = build_tree(decode(raw) for raw in raw_paths)
    summary = [
        format_count(count_directories(tree), "directory", "directories"),
        format_count(len(raw_paths), "file", "files"),
    ]
    if show_sizes:
        summary.append(format_count(sum(sizes.values()), "byte", "bytes"))

    lines = [decode(os.fsencode(root))]
    lines += format_tree(tree, sizes)
    lines += ["", ", ".join(summary)]
    text = "\n".join(lines) + "\n"
    sys.stdout.buffer.write(text.encode("utf-8", "surrogateescape"))


if __name__ == "__main__":
    main()
