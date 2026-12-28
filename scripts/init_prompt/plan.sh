# Print the Python program that turns a file listing into log commands.
# The include below is expanded at build time.
planner_program() {
    cat <<'PYTHON_PROGRAM'
# @include plan.py
PYTHON_PROGRAM
}

# Check for the tools needed to scan the project
can_scan() {
    local tool

    for tool in git python3; do
        if ! command -v "$tool" >/dev/null 2>&1; then
            echo "Warning: $tool was not found, so the log commands could not be generated." >&2
            return 1
        fi
    done
}

# Only .gitignore files at or below the current directory are read
warn_if_below_repository_root() {
    local prefix

    prefix=$(git rev-parse --show-prefix 2>/dev/null) || prefix=""
    if [ -n "$prefix" ]; then
        echo "Warning: This is not the top level of the Git repository. Patterns from .gitignore files in parent directories are not applied." >&2
    fi
}

# Print the log commands that cover the current directory
plan_commands() {
    local root ignore_file
    local listing="$TMP_DIR/listing"

    root=$(pwd -P)
    ignore_file="$root/prompt/.logignore"

    # In a dry run the file may not exist yet
    if [ ! -f "$ignore_file" ]; then
        ignore_file="$TMP_DIR/logignore"
        logignore_template > "$ignore_file"
    fi

    warn_if_below_repository_root
    list_unignored_files "$root" "$root" "$listing" \
        --exclude-standard "--exclude-from=$ignore_file" "--exclude=/prompt/"

    python3 -c "$(planner_program)" "$max_size" < "$listing"
}

# Print placeholder commands for when none could be generated
example_commands() {
    echo "  # log_files README.md Makefile"
    echo "  # log_directory -g src .js .css"
}
