# Find the ignore file that applies to a directory.
#
# Requires get_full_path, and these variables:
#   directory        the directory as given by the user
#   ignore_file_arg  the file given with --ignore-file, or empty

# Absolute path of the given directory
target_dir=""

# Directory that ignore patterns are relative to
root_dir=""

# Absolute path of the ignore file in use (empty if none)
ignore_file=""

resolve_target_dir() {
    target_dir=$(CDPATH= cd -- "$directory" 2>/dev/null && pwd -P) || {
        echo "Error: Directory '$directory' not found or not accessible." >&2
        exit 1
    }
}

# Search upward from the target for prompt/.logignore. The directory containing
# prompt/ becomes the root, or the target itself if there is no such file.
#
# Git does not look inside nested repositories, so if the target is in one,
# that repository becomes the root instead.
locate_project() {
    local dir="$target_dir"
    local nested_repo=""

    root_dir="$target_dir"

    while true; do
        if [[ -f "$dir/prompt/.logignore" ]]; then
            ignore_file="$dir/prompt/.logignore"
            root_dir="${nested_repo:-$dir}"
            return 0
        fi

        if [[ -z "$nested_repo" && -e "$dir/.git" ]]; then
            nested_repo="$dir"
        fi

        if [[ "$dir" == "/" ]]; then
            return 0
        fi
        dir=$(dirname "$dir")
    done
}

# Set root_dir and ignore_file. A file given with --ignore-file replaces the
# project's own.
find_ignore_file() {
    locate_project

    if [[ -z "$ignore_file_arg" ]]; then
        return 0
    fi

    if [[ -f "$ignore_file_arg" ]]; then
        ignore_file=$(get_full_path "$ignore_file_arg")
    else
        echo "Warning: Ignore file '$ignore_file_arg' not found. Continuing without it." >&2
        ignore_file=""
    fi
}
