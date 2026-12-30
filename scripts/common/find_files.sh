# Find the files in a directory that are not ignored.
#
# Requires ignore.sh, list_unignored_files.sh, TMP_DIR, and these variables:
#   directory      the directory as given by the user
#   extensions     the endings of file names to look for, or empty for all files
#   use_gitignore  true to apply .gitignore files too
#   excludes       extra ignore patterns

# Files that were found, relative to the directory
found_files=()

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

    if [ ${#extensions[@]} -eq 0 ]; then
        return 0
    fi

    for ext in "${extensions[@]}"; do
        # Unquoted so that extensions may contain wildcards
        if [[ "$name" == *$ext ]]; then
            return 0
        fi
    done
    return 1
}

# Fill the found_files array
find_files() {
    local path file
    local listing="$TMP_DIR/listing"

    list_candidates "$listing"

    while IFS= read -r -d '' path; do
        file="${directory%/}/$path"

        # Git lists a nested repository as a single entry with a trailing slash
        if [[ "$path" == */ ]]; then
            echo "Note: Skipped nested repository '$file'. Log it separately if needed." >&2
            continue
        fi

        # Regular files only, no symlinks
        if [[ -f "$file" && ! -L "$file" ]] && has_matching_extension "$path"; then
            found_files+=("$path")
        fi
    done < "$listing"
}
