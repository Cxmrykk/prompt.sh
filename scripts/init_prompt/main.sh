#!/bin/bash

# Create a prompt directory skeleton in the current directory.

set -e

# @include files.sh

# @include git_exclude.sh

main() {
    mkdir -p prompt
    create_prompt_script
    create_task_file
    create_logignore_file
    exclude_from_git
}

main "$@"
