# Path of the .logignore file in use (empty if none)
ignore_file=""

# Determine the .logignore file to use
find_ignore_file() {
    if [[ -n "$ignore_file_arg" ]]; then
        if [[ -f "$ignore_file_arg" ]]; then
            ignore_file="$ignore_file_arg"
        else
            echo "Warning: Ignore file '$ignore_file_arg' not found. Continuing without it." >&2
        fi
    elif [[ -f "$directory/.logignore" ]]; then
        ignore_file="$directory/.logignore"
    elif [[ -f ".logignore" ]]; then
        ignore_file=".logignore"
    fi
}

# Append the patterns in the ignore file, if one was found, to excludes
load_ignore_file() {
    local line

    if [[ -z "$ignore_file" || ! -r "$ignore_file" ]]; then
        return 0
    fi

    # read trims leading/trailing whitespace automatically because we omit IFS=
    while read -r line || [[ -n "$line" ]]; do
        # Strip carriage returns (for Windows compatibility)
        line="${line//$'\r'/}"

        # Skip empty lines and lines starting with '#'
        if [[ -z "$line" || "$line" == \#* ]]; then
            continue
        fi

        # Strip trailing slashes (so "node_modules/" becomes "node_modules" for the find command)
        line="${line%/}"

        # Append to our excludes array
        excludes+=("$line")
    done < "$ignore_file"
}
