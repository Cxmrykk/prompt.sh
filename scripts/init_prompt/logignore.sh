# Generate prompt/.logignore from the template and the project's .gitignore
# files. The result is a copy, so later changes to .gitignore have no effect.

# Everything below this line in an existing .logignore is kept
own_patterns_marker="# ===== Your own patterns (kept by init_prompt -r .logignore) ====="

# Print the awk program that rewrites the patterns of a .gitignore file.
# The include below is expanded at build time.
gitignore_program() {
    cat <<'AWK_PROGRAM'
# @include gitignore.awk
AWK_PROGRAM
}

# Only .gitignore files at or below the current directory are copied
warn_if_below_repository_root() {
    local prefix

    prefix=$(git rev-parse --show-prefix 2>/dev/null) || prefix=""
    if [ -n "$prefix" ]; then
        echo "Warning: This is not the top level of the Git repository. Patterns from .gitignore files in parent directories are not copied." >&2
    fi
}

# Print the paths of the project's .gitignore files. Parent directories come
# first, because patterns further down have to win.
list_gitignore_files() {
    local root path
    local patterns="$TMP_DIR/gitignore_patterns"
    local listing="$TMP_DIR/gitignore_listing"

    # Without Git, nested files cannot be found reliably
    if ! command -v git >/dev/null 2>&1; then
        if [ -f .gitignore ]; then
            echo ".gitignore"
        fi
        return 0
    fi

    # Stay out of directories such as node_modules
    logignore_template > "$patterns"
    if [ -f .gitignore ]; then
        echo "" >> "$patterns"
        cat .gitignore >> "$patterns"
    fi

    # The last pattern finds .gitignore files that are ignored themselves
    root=$(pwd -P)
    list_unignored_files "$root" "$root" "$listing" \
        "--exclude-from=$patterns" '--exclude=!.gitignore'

    while IFS= read -r -d '' path; do
        case "$path" in
            *$'\n'*) continue ;;
            .gitignore|*/.gitignore) ;;
            *) continue ;;
        esac
        # Git does not follow symlinks here either
        if [[ -f "$path" && ! -L "$path" ]]; then
            printf '%s\n' "$path"
        fi
    done < "$listing" |
        LC_ALL=C awk -F/ '{ print NF "\t" $0 }' |
        LC_ALL=C sort -n |
        LC_ALL=C cut -f2-
}

# Print the patterns of all .gitignore files, relative to the project root
print_gitignore_patterns() {
    local path directory
    local list="$TMP_DIR/gitignore_files"

    list_gitignore_files > "$list"

    while IFS= read -r path; do
        directory=""
        if [[ "$path" == */* ]]; then
            directory="${path%/*}"
        fi

        echo "# Copied from $path"
        GITIGNORE_DIR="$directory" LC_ALL=C awk "$(gitignore_program)" < "$path"
        echo ""
    done < "$list"
}

# Print the user's own patterns from the existing .logignore, if there are any
print_own_patterns() {
    if [ -f prompt/.logignore ]; then
        LC_ALL=C awk -v marker="$own_patterns_marker" '
            found { print }
            $0 == marker { found = 1 }
        ' prompt/.logignore
    fi
}

print_logignore() {
    local line

    warn_if_below_repository_root

    while IFS= read -r line; do
        case "$line" in
            "# @gitignore")
                print_gitignore_patterns
                ;;
            "# @own_patterns")
                printf '%s\n' "$own_patterns_marker"
                print_own_patterns
                ;;
            *)
                printf '%s\n' "$line"
                ;;
        esac
    done < <(logignore_template)
}

