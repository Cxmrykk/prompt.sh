# Load the cleanup blocks found by the parser and split them into commands.
# The array is declared at file scope so every function can share it.
declare -a cleanup_commands=()

# Print any errors and warnings about the syntax of the given text. This uses
# the same Bash that will run the commands. The C locale avoids unrelated
# warnings about missing locales.
print_syntax_errors() {
    LC_ALL=C "$BASH" -O extglob -n <<< "$1" 2>&1
}

# Check whether the given text is a complete command, as opposed to the start
# of a loop, a quoted string, a here-document, etc.
is_complete_command() {
    local continuation_re='(^|[^\\])(\\\\)*\\$'
    local probe="$1"$'\n)'

    # Bash accepts a trailing line continuation, so check for it separately
    if [[ "$1" =~ $continuation_re ]]; then
        return 1
    fi

    if [ -n "$(print_syntax_errors "$1")" ]; then
        return 1
    fi

    # Bash 3.2 does not warn about an unterminated here-document. The stray
    # parenthesis in the probe is an error, unless it became part of one.
    [ -n "$(print_syntax_errors "$probe")" ]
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
