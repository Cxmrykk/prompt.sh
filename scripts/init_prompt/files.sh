# Files in prompt/ that can be generated. The ignore file comes first, because
# it affects the commands in prompt.sh.
prompt_files=(.logignore prompt.sh prompt.md agent.sh agent.md)

# Print a line of a script template, with the clipboard command filled in
print_script_line() {
    printf '%s\n' "${1//@clipboard/$copy_command}"
}

# Print prompt.sh with log commands for the current directory and a clipboard
# command for this system
print_prompt_script() {
    local commands=""
    local line

    if can_scan; then
        commands=$(plan_commands)
    fi
    if [ -z "$commands" ]; then
        commands=$(example_commands)
    fi
    load_copy_command

    while IFS= read -r line; do
        if [[ "$line" == *"# @commands" ]]; then
            printf '%s\n' "$commands"
        else
            print_script_line "$line"
        fi
    done < <(prompt_script_template)
}

# Print agent.sh with a clipboard command for this system
print_agent_script() {
    local line

    load_copy_command

    while IFS= read -r line; do
        print_script_line "$line"
    done < <(agent_script_template)
}

# Print the generated contents of a file, given by name
print_file() {
    case "$1" in
        .logignore) print_logignore ;;
        prompt.sh) print_prompt_script ;;
        prompt.md) prompt_template ;;
        agent.sh) print_agent_script ;;
        agent.md) agent_template ;;
    esac
}

# Check whether a file should be created if it is missing. With --reset, that
# only goes for the agent files, and only if they are asked for.
is_created_by_default() {
    case "$1" in
        agent.*) [ "$agent" = true ] ;;
        *) [ ${#reset_files[@]} -eq 0 ] ;;
    esac
}

# Create a file in prompt/, given by name. An existing file is only replaced
# with --reset, and is backed up first.
write_file() {
    local path="prompt/$1"
    local new_file="$TMP_DIR/new_file"
    local action="Created"

    if [ -e "$path" ] && ! is_reset "$1"; then
        echo "Skipped: $path already exists (use '-r $1' to reset it)"
        return 0
    fi

    # Go through a temporary file, so that a failure leaves nothing half
    # written, and because .logignore is based on the existing file
    print_file "$1" > "$new_file"

    if [ -e "$path" ]; then
        if [ "$(cat "$path")" = "$(cat "$new_file")" ]; then
            echo "Unchanged: $path"
            return 0
        fi
        back_up_file "$1"
        action="Reset"
    fi

    cat "$new_file" > "$path"
    if [[ "$1" == *.sh ]]; then
        chmod +x "$path"
    fi
    echo "$action: $path"
}

# Create and reset files as requested
write_files() {
    local name

    mkdir -p prompt
    for name in "${prompt_files[@]}"; do
        if is_reset "$name" || is_created_by_default "$name"; then
            write_file "$name"
        fi
    done
}

# Print the files given with --reset, or else prompt.sh
print_dry_run() {
    local name

    if [ ${#reset_files[@]} -eq 0 ]; then
        print_file prompt.sh
        return 0
    fi

    for name in "${prompt_files[@]}"; do
        if is_reset "$name"; then
            echo "Contents of prompt/$name:" >&2
            print_file "$name"
        fi
    done
}

# Older versions kept the task in task.md. A prompt.sh from that time still
# prints that file, while a new one does not.
warn_about_old_task_file() {
    if [ -e prompt/task.md ]; then
        echo "Warning: prompt/task.md is now called prompt/prompt.md. Move your task there, and make sure that prompt/prompt.sh prints prompt.md." >&2
    fi
}

