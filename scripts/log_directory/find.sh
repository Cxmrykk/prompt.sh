# Matching files, in the order they will be printed
files=()

# Helper function to sort files (directories first, then files)
sort_files_dir_first() {
    if command -v python3 >/dev/null 2>&1; then
        python3 "$PYTHON_HELPER" --sort
    else
        # Fallback to standard alphabetical sort if Python is not available
        sort
    fi
}

# Fill the files array from directory, extensions and excludes
collect_files() {
    local ext exc file
    local first=true
    local ext_args=()

    # Construct find command arguments safely using a Bash array
    local find_args=("$directory" "-type" "f")

    # Construct extension grouping
    for ext in "${extensions[@]}"; do
        if [ "$first" = true ]; then
            ext_args+=("-name" "*$ext")
            first=false
        else
            ext_args+=("-o" "-name" "*$ext")
        fi
    done

    # Add grouping parenthesis for the extensions
    find_args+=("(" "${ext_args[@]}" ")")

    # Append negative path constraints for exclusions
    for exc in "${excludes[@]}"; do
        find_args+=("-not" "-path" "*$exc*")
    done

    # Execute find safely and collect matching files into an array
    if [ "$sort_top" = true ]; then
        while IFS= read -r file; do
            [[ -n "$file" ]] && files+=("$file")
        done < <(find "${find_args[@]}" -printf "%s\t%p\n" | sort -nr | cut -f2-)
    else
        while IFS= read -r file; do
            [[ -n "$file" ]] && files+=("$file")
        done < <(find "${find_args[@]}" | sort_files_dir_first)
    fi
}
