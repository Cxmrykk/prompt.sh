#!/usr/bin/env bash

# Create a prompt directory skeleton in the current directory.

set -e

# @include args.sh

# @include ../common/tmp_dir.sh

# @include ../common/list_unignored_files.sh

# @include ../common/clipboard.sh

# @include copy_command.sh

# @include templates.sh

# @include logignore.sh

# @include plan.sh

# @include backup.sh

# @include files.sh

# @include git_exclude.sh

main() {
    parse_args "$@"
    create_tmp_dir

    if [ "$dry_run" = true ]; then
        print_dry_run
        return 0
    fi

    write_files
    exclude_from_git
    warn_about_old_task_file
}

main "$@"

