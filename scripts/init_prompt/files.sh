# Print the skeleton for prompt.sh, with a marker line for the log commands.
# The include below is expanded at build time.
prompt_template() {
    cat <<'PROMPT_TEMPLATE'
# @include prompt.template.sh
PROMPT_TEMPLATE
}

# Print the skeleton for task.md
task_template() {
    cat <<'TASK_TEMPLATE'
# Task

[**Describe the task here**. Statement below is for the `apply_changes` command when copying the model response.]

Provide the untruncated code block for each file, followed by bash commands to run for cleanup.
TASK_TEMPLATE
}

# Print the default .logignore.
# The include below is expanded at build time.
logignore_template() {
    cat <<'LOGIGNORE_TEMPLATE'
# @include logignore.template
LOGIGNORE_TEMPLATE
}

# Print prompt.sh with log commands for the current directory
print_prompt_script() {
    local commands=""
    local line

    if can_scan; then
        commands=$(plan_commands)
    fi
    if [ -z "$commands" ]; then
        commands=$(example_commands)
    fi

    while IFS= read -r line; do
        if [[ "$line" == *"# @commands" ]]; then
            printf '%s\n' "$commands"
        else
            printf '%s\n' "$line"
        fi
    done < <(prompt_template)
}

# An existing file is only replaced with --force
create_prompt_script() {
    local action="Created"

    if [ -e prompt/prompt.sh ]; then
        if [ "$force" != true ]; then
            echo "Skipped: prompt/prompt.sh already exists (use --force to regenerate it)"
            return 0
        fi
        action="Regenerated"
    fi

    # Go through a temporary file, so that a failure leaves nothing half written
    print_prompt_script > "$TMP_DIR/prompt.sh"
    cat "$TMP_DIR/prompt.sh" > prompt/prompt.sh
    chmod +x prompt/prompt.sh
    echo "$action: prompt/prompt.sh"
}

# Existing files are never overwritten
create_task_file() {
    if [ -e prompt/task.md ]; then
        echo "Skipped: prompt/task.md already exists"
        return 0
    fi

    task_template > prompt/task.md
    echo "Created: prompt/task.md"
}

# Existing files are never overwritten
create_logignore_file() {
    if [ -e prompt/.logignore ]; then
        echo "Skipped: prompt/.logignore already exists"
        return 0
    fi

    logignore_template > prompt/.logignore
    echo "Created: prompt/.logignore"
}
