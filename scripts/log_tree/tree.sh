# Print the Python program that renders the tree.
# The include below is expanded at build time.
tree_program() {
    cat <<'PYTHON_PROGRAM'
# @include tree.py
PYTHON_PROGRAM
}

require_python() {
    if ! command -v python3 >/dev/null 2>&1; then
        echo "Error: Python 3 is required but was not found." >&2
        exit 1
    fi
}

# Print the tree of found_files
print_tree() {
    echo "\`\`\`text"
    printf '%s\0' "${found_files[@]}" |
        python3 -c "$(tree_program)" "$directory" "$show_sizes" || exit 1
    echo "\`\`\`"
    echo ""
}
