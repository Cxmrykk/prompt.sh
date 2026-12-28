# Function to print file content with syntax highlighting
print_file_content() {
    local file_path="$1"
    local display_path="$file_path"

    if [ "$full_path" = true ]; then
        display_path=$(get_full_path "$file_path")
    fi

    local extension="${file_path##*.}"
    local fence="\`\`\`"

    # Determine extension logic
    if [[ "$file_path" != *.* && "$file_path" == "$extension" ]]; then
        :
    elif [[ "$file_path" == .* && "$extension" == "${file_path#.}" ]]; then
        :
    elif [[ "$extension" == "" ]]; then
        extension="txt"
    fi

    # SPECIAL HANDLING FOR MARKDOWN
    # If the file is .md, use 4 backticks so 3-backtick blocks inside the file don't break the log
    if [[ "$extension" == "md" ]]; then
        fence="\`\`\`\`"
    fi

    echo "\`$display_path\`:"
    echo ""
    echo "$fence$extension"
    cat "$file_path"
    echo ""
    echo "$fence"
    echo ""
}
