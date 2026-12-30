"""Sort file paths, with directories before files at every level.

Reads newline-separated paths from stdin.
"""
import os
import sys


def sort_key(path):
    *directories, name = path.split("/")
    key = [(0, directory.lower(), directory) for directory in directories]
    key.append((1, name.lower(), name))
    return key


def main():
    lines = sys.stdin.buffer.read().split(b"\n")
    paths = [os.fsdecode(line) for line in lines if line]
    for path in sorted(paths, key=sort_key):
        sys.stdout.buffer.write(os.fsencode(path) + b"\n")


if __name__ == "__main__":
    main()
