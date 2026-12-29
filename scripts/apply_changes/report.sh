# Print a coloured title followed by a bulleted list; silent if the list is empty.
# Usage: print_list <ansi colour> <title> [item ...]
print_list() {
    local color="$1"
    local title="$2"
    local item
    shift 2

    if [ $# -eq 0 ]; then
        return 0
    fi

    echo -e "\033[${color}m${title}\033[0m"
    for item in "$@"; do
        echo "  - $item"
    done
    echo ""
}

print_notes() {
    print_list "1;33" "NOTE: Skipped blocks that contained only a path header (no content):" "${empty_targets[@]}"
    print_list "1;33" "NOTE: Skipped blocks that cannot be applied:" "${skipped_blocks[@]}"
}

print_warnings() {
    print_list "1;31" "WARNING: Ignored invalid paths (Path Traversal attempt detected):" "${invalid_targets[@]}"
    print_list "1;31" "WARNING: Edits failed, so these files will be left alone:" "${failed_edits[@]}"
    print_list "1;33" "WARNING: Path appeared in multiple blocks (only the LAST one will be used):" "${duplicate_targets[@]}"
    print_notes
}

print_summary() {
    print_list "1;33" "Files to OVERWRITE:" "${overwrite_targets[@]}"
    print_list "1;36" "Files to EDIT:" "${edit_labels[@]}"
    print_list "1;32" "Files to CREATE (New):" "${new_targets[@]}"
}

# Succeeds if the user agrees to write the files, and fails if they decline.
# Exits the script if there is no input to read (e.g. CTRL+D).
confirm_changes() {
    local choice

    read -r -p "Proceed with applying these changes? (y/n): " choice || {
        echo ""
        echo "Aborted."
        exit 1
    }
    echo ""
    [[ "$choice" =~ ^[Yy]$ ]]
}

# Print the outcome after the files are written
print_result() {
    echo ""
    if [ ${#failed_edits[@]} -gt 0 ]; then
        echo -e "\033[1;33mChanges applied, except for ${#failed_edits[@]} file(s) with failed edits.\033[0m"
    else
        echo -e "\033[1;32mSuccess! All changes applied.\033[0m"
    fi
}
