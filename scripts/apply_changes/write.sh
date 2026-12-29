# Write every accepted block to its destination
write_files() {
    local i target tmp

    # Overwrite existing files
    for i in "${!overwrite_targets[@]}"; do
        target="${overwrite_targets[$i]}"
        tmp="${overwrite_tmps[$i]}"
        echo "Updating: $target"
        cat "$tmp" > "$target"
    done

    # Save the results of the edits, which were prepared earlier
    for i in "${!edit_targets[@]}"; do
        target="${edit_targets[$i]}"
        tmp="${edit_results[$i]}"
        echo "Editing: $target"
        cat "$tmp" > "$target"
    done

    # Create new files
    for i in "${!new_targets[@]}"; do
        target="${new_targets[$i]}"
        tmp="${new_tmps[$i]}"

        echo "Creating: $target"
        # Ensure the directory exists before attempting to write the file
        mkdir -p "$(dirname "$target")"
        cat "$tmp" > "$target"
    done
}
