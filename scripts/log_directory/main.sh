#!/usr/bin/env bash

# Log the contents of every matching file in a directory as Markdown code blocks.

# @include args.sh

# @include ../common/usage_block.sh

# @include ../common/tmp_dir.sh

# @include ../common/get_full_path.sh

# @include ../common/list_unignored_files.sh

# @include ../common/ignore.sh

# @include ../common/find_files.sh

# @include ../common/fence.sh

# @include excluded_files.sh

# @include find.sh

# @include output.sh

main() {
    local file

    parse_args "$@"

    # A directory and at least one extension are required
    if [ ${#args[@]} -lt 2 ]; then
        print_usage
        exit 1
    fi

    directory="${args[0]}"
    extensions=("${args[@]:1}")

    resolve_target_dir
    find_ignore_file
    resolve_excluded_files
    create_tmp_dir
    collect_files

    for file in "${files[@]}"; do
        print_file_content "$file"
    done
}

main "$@"
