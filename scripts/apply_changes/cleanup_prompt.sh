# Terminal interaction for a single cleanup command.
#
# These functions share the cleanup_* variables of run_cleanup_commands. The
# prefix keeps them apart from variables set by the cleanup commands.

print_cleanup_overview() {
    local newline=$'\n'
    local items=()
    local command

    for command in "${cleanup_commands[@]}"; do
        # Align the remaining lines of multi-line commands with the first
        command=${command//$newline/$newline    }
        items+=("$command")
    done

    echo ""
    print_list "1;36" "Cleanup commands:" "${items[@]}"
}

print_cleanup_command() {
    echo ""
    echo -e "\033[1;36mCommand $cleanup_index of $cleanup_total:\033[0m"
    printf '%s\n' "$cleanup_command" | sed 's/^/    /'
}

# Bash 3.2, which comes with macOS, lacks some options of "read"
has_modern_read() {
    [ "${BASH_VERSINFO[0]}" -ge 4 ]
}

# Drop pending key presses, so that keys pressed while a command was running
# are not taken as an answer. Piped input is left alone.
discard_pending_input() {
    local ignored terminal_settings

    if [ ! -t 0 ]; then
        return 0
    fi

    if has_modern_read; then
        while read -r -s -n 1 -t 0.01 ignored; do
            :
        done
    else
        # Make the terminal report the end of input after 0.1 seconds without
        # any, instead of waiting for more
        terminal_settings=$(stty -g)
        stty -icanon -echo min 0 time 1
        cat > /dev/null
        stty "$terminal_settings"
    fi
}

# Wait for one of the shortcut keys and set cleanup_action accordingly
read_cleanup_action() {
    local key

    cleanup_action=""
    discard_pending_input
    printf '[r]un  [a]ll remaining  [s]kip  [e]dit  [q]uit: '

    while [ -z "$cleanup_action" ]; do
        # Without any more input, nothing can be approved
        IFS= read -r -s -n 1 key || key="q"

        case "$key" in
            r|R) cleanup_action="run" ;;
            a|A) cleanup_action="all" ;;
            s|S) cleanup_action="skip" ;;
            e|E) cleanup_action="edit" ;;
            q|Q) cleanup_action="quit" ;;
            # Arrow keys and the like send several characters starting with
            # Escape. The rest must not be read as shortcuts.
            $'\033') discard_pending_input ;;
        esac
    done
    echo "$cleanup_action"
}

# Print the editor command to use for commands that cannot be edited in place
find_editor() {
    local name

    if [ -n "${VISUAL:-${EDITOR:-}}" ]; then
        echo "${VISUAL:-$EDITOR}"
        return 0
    fi

    for name in nano vim vi; do
        if command -v "$name" >/dev/null 2>&1; then
            echo "$name"
            return 0
        fi
    done
    return 1
}

# Let the user change cleanup_command. It is not run here.
edit_cleanup_command() {
    local comment_re='^[[:space:]]*#'
    local blank_re='^[[:space:]]*$'
    local edit_file="$cleanup_dir/edit.sh"
    local code="$cleanup_command"
    local edited=""
    local editor

    # A single line with comments above it can still be edited in place
    while [[ "$code" == *$'\n'* && "$code" =~ $comment_re ]]; do
        code="${code#*$'\n'}"
    done

    if [[ "$code" == *$'\n'* ]] || ! has_modern_read; then
        editor=$(find_editor) || {
            echo "No editor found. Set EDITOR to edit this command." >&2
            return 0
        }
        printf '%s\n' "$cleanup_command" > "$edit_file"
        # Unquoted because the variable may contain options, e.g. "code --wait"
        $editor "$edit_file" || {
            echo "The editor failed, so the command is unchanged." >&2
            return 0
        }
        edited=$(< "$edit_file")
    else
        IFS= read -r -e -i "$code" -p "> " edited || edited=""
    fi

    if [[ "$edited" =~ $blank_re ]]; then
        echo "Nothing entered, so the command is unchanged."
        return 0
    fi
    cleanup_command="$edited"
}
