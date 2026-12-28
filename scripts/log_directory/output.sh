# Print the visual tree of the collected files
print_tree_view() {
    if ! command -v python3 >/dev/null 2>&1; then
        echo "Error: Python 3 is required to generate the tree view but was not found." >&2
        exit 1
    fi

    echo "\`\`\`text"
    printf '%s\n' "${files[@]}" | python3 "$PYTHON_HELPER" --tree "$directory"
    echo "\`\`\`"
    echo ""
}

# Function to print file content with syntax highlighting
print_file_content() {
    local file="$1"
    local display_path="$file"

    if [ "$full_path" = true ]; then
        display_path=$(get_full_path "$file")
    fi

    local extension="${file##*.}"
    local fence="\`\`\`"

    # If the file is a markdown file, use 4 backticks as the fence
    # to allow 3-backtick blocks inside the file to display correctly.
    if [[ "$extension" == "md" ]]; then
        fence="\`\`\`\`"
    fi

    echo "\`$display_path\`:"
    echo ""
    echo "$fence$extension"
    cat "$file"
    echo ""
    echo "$fence"
    echo ""
}
