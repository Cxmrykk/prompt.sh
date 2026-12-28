# Load the cleanup blocks found by the parser and split them into commands.
# The array is declared at file scope so every function can share it.
declare -a cleanup_commands=()

# Check whether the given text is a complete command, as opposed to the start
# of a loop, a quoted string, a here-document, etc.
is_complete_command() {
    local continuation_re='(^|[^\\])(\\\\)*\\$'

    # Bash accepts a trailing line continuation, so check for it separately
    if [[ "$1" =~ $continuation_re ]]; then
        return 1
    fi

    # An unterminated here-document only causes a warning, so any output counts.
    # The C locale avoids unrelated warnings about missing locales.
    [ -z "$(LC_ALL=C bash -O extglob -n <<< "$1" 2>&1)" ]
}

# Append the commands in a file to cleanup_commands. Comments are kept with the
# command that follows them.
split_commands() {
    local blank_re='^[[:space:]]*$'
    local comment_re='^[[:space:]]*#'
    local pending=""
    local has_code=false
    local line

    while IFS= read -r line || [ -n "$line" ]; do
        if [ "$has_code" = false ]; then
            # Skip blank lines between commands, and a leading shebang
            if [[ "$line" =~ $blank_re ]]; then
                continue
            fi
            if [[ -z "$pending" && "$line" == "#!"* ]]; then
                continue
            fi
            if [[ "$line" =~ $comment_re ]]; then
                pending+="$line"$'\n'
                continue
            fi
        fi

        has_code=true
        pending+="$line"
        if is_complete_command "$pending"; then
            cleanup_commands+=("$pending")
            pending=""
            has_code=false
        else
            pending+=$'\n'
        fi
    done < "$1"

    # Text that never became complete has a syntax error. Keep it as a single
    # command, so that it is still shown and can be edited.
    if [ "$has_code" = true ]; then
        cleanup_commands+=("${pending%$'\n'}")
    fi
}

load_cleanup_commands() {
    local block

    if [ ! -f "$TMP_DIR/cleanup.txt" ]; then
        return 0
    fi

    while IFS= read -r block; do
        split_commands "$block"
    done < "$TMP_DIR/cleanup.txt"
}
