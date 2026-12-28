# Matching files, in the order they will be printed
files=()

# Write the NUL-separated paths of all files that are not ignored to the given
# file, relative to target_dir.
list_candidates() {
    local output="$1"
    local pattern
    local ls_args=()

    if [ "$use_gitignore" = true ]; then
        ls_args+=(--exclude-standard)
    fi
    if [[ -n "$ignore_file" ]]; then
        ls_args+=("--exclude-from=$ignore_file")
    fi
    for pattern in "${excludes[@]}"; do
        ls_args+=("--exclude=$pattern")
    done

    list_unignored_files "$root_dir" "$target_dir" "$output" "${ls_args[@]}"
}

# Check whether a path ends with one of the requested extensions
has_matching_extension() {
    local name="${1##*/}"
    local ext

    for ext in "${extensions[@]}"; do
        # Unquoted so that extensions may contain wildcards
        if [[ "$name" == *$ext ]]; then
            return 0
        fi
    done
    return 1
}

# Sort paths from stdin (directories first, then files)
sort_files_dir_first() {
    if command -v python3 >/dev/null 2>&1; then
        python3 "$PYTHON_HELPER" --sort
    else
        # Fallback to standard alphabetical sort if Python is not available
        sort
    fi
}

# Print the size in bytes and the path of each given file, separated by a tab.
# The options of stat differ between systems, so this uses wc.
print_file_sizes() {
    local file size

    for file in "$@"; do
        size=$(wc -c < "$file")
        # The arithmetic drops the padding that some versions of wc add
        printf '%s\t%s\n' "$((size))" "$file"
    done
}

# Print the given paths in the requested order
sort_files() {
    if [ "$sort_top" = true ]; then
        print_file_sizes "$@" | sort -nr | cut -f2-
    else
        printf '%s\n' "$@" | sort_files_dir_first
    fi
}

# Fill the files array from directory, extensions, ignore patterns and
# excluded files
collect_files() {
    local path file
    local matches=()
    local listing="$TMP_DIR/listing"

    list_candidates "$listing"

    while IFS= read -r -d '' path; do
        file="${directory%/}/$path"

        # Git lists a nested repository as a single entry with a trailing slash
        if [[ "$path" == */ ]]; then
            echo "Note: Skipped nested repository '$file'. Log it separately if needed." >&2
            continue
        fi

        if is_excluded_file "$path"; then
            continue
        fi

        # Regular files only, no symlinks
        if [[ -f "$file" && ! -L "$file" ]] && has_matching_extension "$path"; then
            matches+=("$file")
        fi
    done < "$listing"

    if [ ${#matches[@]} -eq 0 ]; then
        return 0
    fi

    while IFS= read -r file; do
        [[ -n "$file" ]] && files+=("$file")
    done < <(sort_files "${matches[@]}")
}
