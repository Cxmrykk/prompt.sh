#!/usr/bin/env bash

# Create a prompt directory skeleton in the current directory.

set -e

# @include args.sh

# @include ../common/tmp_dir.sh

# @include ../common/list_unignored_files.sh

# @include ../common/clipboard.sh

# @include copy_command.sh

# @include templates.sh

# @include plan.sh

# @include files.sh

# @include git_exclude.sh

main() {
    parse_args "$@"
    create_tmp_dir

    if [ "$dry_run" = true ]; then
        print_prompt_script
        return 0
    fi

    mkdir -p prompt
    # The ignore file comes first, because it affects the generated commands
    create_text_file .logignore logignore_template
    create_script prompt.sh print_prompt_script
    create_text_file prompt.md prompt_template
    if [ "$agent" = true ]; then
        create_script agent.sh print_agent_script
        create_text_file agent.md agent_template
    fi
    exclude_from_git
    warn_about_old_task_file
}

main "$@"
