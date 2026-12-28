#!/usr/bin/env bash

# Create a prompt directory skeleton in the current directory.

set -e

# @include args.sh

# @include ../common/tmp_dir.sh

# @include ../common/list_unignored_files.sh

# @include ../common/clipboard.sh

# @include copy_command.sh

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
    create_logignore_file
    create_prompt_script
    create_task_file
    exclude_from_git
}

main "$@"
