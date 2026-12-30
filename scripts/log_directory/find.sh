# Matching files, in the order they will be printed
files=()

# Print the Python program that sorts paths.
# The include below is expanded at build time.
sort_program() {
    cat <<'PYTHON_PROGRAM'
# @include sort.py
PYTHON_PROGRAM
}

# Sort paths from stdin (directories first, then files)
sort_files_dir_first() {
    if command -v python3 >/dev/null 2>&1; then
        python3 -c "$(sort_program)"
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

# Fill the files array with the files that were found and are not excluded
collect_files() {
    local path file
    local matches=()

    find_files

    for path in "${found_files[@]}"; do
        if ! is_excluded_file "$path"; then
            matches+=("${directory%/}/$path")
        fi
    done

    if [ ${#matches[@]} -eq 0 ]; then
        return 0
    fi

    while IFS= read -r file; do
        [[ -n "$file" ]] && files+=("$file")
    done < <(sort_files "${matches[@]}")
}
