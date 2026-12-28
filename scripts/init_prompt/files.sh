# Print the skeleton for prompt.sh.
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

Describe the task here.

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

# Existing files are never overwritten
create_prompt_script() {
    if [ -e prompt/prompt.sh ]; then
        echo "Skipped: prompt/prompt.sh already exists"
        return 0
    fi

    prompt_template > prompt/prompt.sh
    chmod +x prompt/prompt.sh
    echo "Created: prompt/prompt.sh"
}

create_task_file() {
    if [ -e prompt/task.md ]; then
        echo "Skipped: prompt/task.md already exists"
        return 0
    fi

    task_template > prompt/task.md
    echo "Created: prompt/task.md"
}

create_logignore_file() {
    if [ -e prompt/.logignore ]; then
        echo "Skipped: prompt/.logignore already exists"
        return 0
    fi

    logignore_template > prompt/.logignore
    echo "Created: prompt/.logignore"
}
