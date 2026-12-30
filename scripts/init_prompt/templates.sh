# Print the skeleton for prompt.sh, with markers for the log commands and the
# clipboard command.
# The include below is expanded at build time.
prompt_script_template() {
    cat <<'PROMPT_SCRIPT_TEMPLATE'
# @include prompt.template.sh
PROMPT_SCRIPT_TEMPLATE
}

# Print the skeleton for prompt.md.
# The include below is expanded at build time.
prompt_template() {
    cat <<'PROMPT_TEMPLATE'
# @include prompt.template
PROMPT_TEMPLATE
}

# Print the skeleton for agent.sh, with a marker for the clipboard command.
# The include below is expanded at build time.
agent_script_template() {
    cat <<'AGENT_SCRIPT_TEMPLATE'
# @include agent.template.sh
AGENT_SCRIPT_TEMPLATE
}

# Print the instructions for agent.md.
# The include below is expanded at build time.
agent_template() {
    cat <<'AGENT_TEMPLATE'
# @include agent.template
AGENT_TEMPLATE
}

# Print the default .logignore.
# The include below is expanded at build time.
logignore_template() {
    cat <<'LOGIGNORE_TEMPLATE'
# @include logignore.template
LOGIGNORE_TEMPLATE
}
