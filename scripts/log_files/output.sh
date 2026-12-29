# Print the path to show above a file
get_display_path() {
    if [ "$full_path" = true ]; then
        get_full_path "$1"
    else
        printf '%s\n' "$1"
    fi
}

# Print the language to put after the opening fence
get_language() {
    local file_path="$1"
    local extension="${file_path##*.}"

    # Determine extension logic
    if [[ "$file_path" != *.* && "$file_path" == "$extension" ]]; then
        :
    elif [[ "$file_path" == .* && "$extension" == "${file_path#.}" ]]; then
        :
    elif [[ "$extension" == "" ]]; then
        extension="txt"
    fi
    printf '%s\n' "$extension"
}

# Print the fence to use for a language
get_fence() {
    # SPECIAL HANDLING FOR MARKDOWN
    # If the file is .md, use 4 backticks so 3-backtick blocks inside the file don't break the log
    if [[ "$1" == "md" ]]; then
        echo "\`\`\`\`"
    else
        echo "\`\`\`"
    fi
}

# Function to print file content with syntax highlighting
print_file_content() {
    local file_path="$1"
    local display_path language fence

    display_path=$(get_display_path "$file_path")
    language=$(get_language "$file_path")
    fence=$(get_fence "$language")

    echo "\`$display_path\`:"
    echo ""
    echo "$fence$language"
    cat "$file_path"
    echo ""
    echo "$fence"
    echo ""
}

# Print the lines requested with --lines, with a labelled block for each range.
# The blocks must match the file exactly, because edits are based on them.
print_file_lines() {
    local file_path="$1"
    local display_path language fence total total_label ranges start end

    total=$(count_lines "$file_path")
    total_label="$total lines"
    if [ "$total" -eq 1 ]; then
        total_label="1 line"
    fi

    ranges=$(select_line_ranges "$total")
    if [ -z "$ranges" ]; then
        echo "Warning: None of the requested lines exist in '$file_path' ($total_label). Skipping." >&2
        return 0
    fi

    display_path=$(get_display_path "$file_path")
    language=$(get_language "$file_path")
    fence=$(get_fence "$language")

    echo "\`$display_path\` ($total_label):"
    echo ""
    while read -r start end; do
        if [ "$start" -eq "$end" ]; then
            echo "Line $start:"
        else
            echo "Lines $start-$end:"
        fi
        echo ""
        echo "$fence$language"
        print_line_range "$file_path" "$start" "$end" "$total"
        echo "$fence"
        echo ""
    done <<< "$ranges"
}
