"""Sort file paths (directories first) or render them as a tree.

Reads newline-separated paths from stdin.

Usage: tree.py --sort
       tree.py --tree [root]
"""
import sys
import os

def build_trie(paths, root_name=None):
    trie = {}
    unique_dirs = set()
    for path in paths:
        if root_name:
            rel_path = os.path.relpath(path, root_name)
            if rel_path == ".":
                continue
            parts = rel_path.split(os.sep)
            # Track unique directory paths
            for i in range(1, len(parts)):
                unique_dirs.add(os.sep.join(parts[:i]))
        else:
            parts = path.split(os.sep)

        current = trie
        for i, part in enumerate(parts):
            if i == len(parts) - 1 and not root_name:
                current[part] = path
            else:
                current = current.setdefault(part, {})
    return trie, unique_dirs

def get_sorted_paths(node):
    dirs = []
    files = []
    for k, v in node.items():
        if isinstance(v, dict):
            dirs.append(k)
        else:
            files.append(k)
    dirs.sort(key=lambda s: s.lower())
    files.sort(key=lambda s: s.lower())

    result = []
    for d in dirs:
        result.extend(get_sorted_paths(node[d]))
    for f in files:
        result.append(node[f])
    return result

def print_tree(node, prefix="", is_root=True, name=""):
    if is_root:
        print(name)
        print_tree(node, prefix="", is_root=False)
    else:
        # Sort directories (non-empty dicts) first, then files
        items = sorted(node.keys(), key=lambda k: (0 if node[k] else 1, k.lower()))
        for i, key in enumerate(items):
            is_last = (i == len(items) - 1)
            connector = "└── " if is_last else "├── "
            print(f"{prefix}{connector}{key}")
            if node[key]:
                new_prefix = prefix + ("    " if is_last else "│   ")
                print_tree(node[key], new_prefix, is_root=False)

def main():
    if len(sys.argv) < 2:
        sys.exit(1)

    mode = sys.argv[1]
    paths = [line.strip() for line in sys.stdin if line.strip()]

    if mode == "--sort":
        trie, _ = build_trie(paths)
        for p in get_sorted_paths(trie):
            print(p)
    elif mode == "--tree":
        root_name = sys.argv[2] if len(sys.argv) > 2 else "."
        trie, unique_dirs = build_trie(paths, root_name)
        print_tree(trie, name=root_name)

        dir_count = len(unique_dirs)
        file_count = len(paths)
        dir_label = "directory" if dir_count == 1 else "directories"
        file_label = "file" if file_count == 1 else "files"
        print(f"\n{dir_count} {dir_label}, {file_count} {file_label}")

if __name__ == "__main__":
    main()
