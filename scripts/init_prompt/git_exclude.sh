# Add prompt to .git/info/exclude, if that file exists and lacks the entry
exclude_from_git() {
    local exclude_file=".git/info/exclude"

    if [ ! -f "$exclude_file" ]; then
        return 0
    fi

    if grep -qxF "prompt" "$exclude_file"; then
        echo "Skipped: prompt is already in $exclude_file"
        return 0
    fi

    # Avoid joining onto a last line that has no trailing newline
    if [ -n "$(tail -c 1 "$exclude_file")" ]; then
        echo "" >> "$exclude_file"
    fi

    echo "prompt" >> "$exclude_file"
    echo "Updated: $exclude_file"
}
