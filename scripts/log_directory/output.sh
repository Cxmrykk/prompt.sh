# Function to print file content with syntax highlighting
print_file_content() {
    local file="$1"
    local display_path="$file"
    local extension="${file##*.}"
    local fence

    if [ "$full_path" = true ]; then
        display_path=$(get_full_path "$file")
    fi
    fence=$(choose_fence < "$file")

    echo "\`$display_path\`:"
    echo ""
    echo "$fence$extension"
    cat "$file"
    echo ""
    echo "$fence"
    echo ""
}
