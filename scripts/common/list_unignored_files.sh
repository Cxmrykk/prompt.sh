# Write the NUL-separated paths of all files that are not ignored to the given
# file, relative to the listed directory. Requires TMP_DIR.
#
# Usage: list_unignored_files <root> <directory> <output file> [ls-files option ...]
#
# Ignore patterns are relative to the root, and are passed as ls-files options.
#
# Git does the pattern matching. The empty temporary repository makes it treat
# every file as untracked, so the project's index has no effect, and its
# .gitignore files are only read when --exclude-standard is given.
list_unignored_files() {
    local root="$1"
    local dir="$2"
    local output="$3"
    shift 3

    if ! command -v git >/dev/null 2>&1; then
        echo "Error: Git is required but was not found." >&2
        exit 1
    fi

    git init -q --template= "$TMP_DIR" || exit 1
    git -C "$dir" --git-dir="$TMP_DIR/.git" --work-tree="$root" \
        ls-files -z --others "$@" > "$output" || exit 1
}
