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
