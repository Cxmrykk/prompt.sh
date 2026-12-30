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

# Create an executable script in prompt/. An existing file is only replaced
# with --force.
#
# Usage: create_script <name> <function that prints it>
create_script() {
    local path="prompt/$1"
    local print_function="$2"
    local action="Created"

    if [ -e "$path" ]; then
        if [ "$force" != true ]; then
            echo "Skipped: $path already exists (use --force to regenerate it)"
            return 0
        fi
        action="Regenerated"
    fi

    # Go through a temporary file, so that a failure leaves nothing half written
    "$print_function" > "$TMP_DIR/script"
    cat "$TMP_DIR/script" > "$path"
    chmod +x "$path"
    echo "$action: $path"
}

# Create a text file in prompt/. Existing files are never overwritten.
#
# Usage: create_text_file <name> <function that prints it>
create_text_file() {
    local path="prompt/$1"
    local print_function="$2"

    if [ -e "$path" ]; then
        echo "Skipped: $path already exists"
        return 0
    fi

    "$print_function" > "$path"
    echo "Created: $path"
}

# Older versions kept the task in task.md. A prompt.sh from that time still
# prints that file, while a new one does not.
warn_about_old_task_file() {
    if [ -e prompt/task.md ]; then
        echo "Warning: prompt/task.md is now called prompt/prompt.md. Move your task there, and make sure that prompt/prompt.sh prints prompt.md." >&2
    fi
}
