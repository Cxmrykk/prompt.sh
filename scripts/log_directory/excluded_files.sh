# Absolute paths of the files given with --exclude-files, as keys
declare -A excluded_paths=()

# Resolve the --exclude-files arguments, which are relative to the current
# directory. Files that no longer exist are ignored.
resolve_excluded_files() {
    local file resolved

    for file in "${excluded_files[@]}"; do
        # Keep names with a leading dash from being read as options
        if [[ "$file" != /* ]]; then
            file="./$file"
        fi
        if [[ ! -e "$file" ]]; then
            continue
        fi

        resolved=$(get_full_path "$file")
        if [[ -n "$resolved" ]]; then
            excluded_paths["$resolved"]=1
        fi
    done
}

# Check a path relative to target_dir against the excluded files
is_excluded_file() {
    local absolute="${target_dir%/}/$1"

    [[ -n "${excluded_paths[$absolute]}" ]]
}
