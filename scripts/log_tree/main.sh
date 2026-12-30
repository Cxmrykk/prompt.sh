#!/usr/bin/env bash

# Print a tree of the files in a directory as a Markdown code block.

# @include args.sh

# @include ../common/usage_block.sh

# @include ../common/tmp_dir.sh

# @include ../common/get_full_path.sh

# @include ../common/list_unignored_files.sh

# @include ../common/ignore.sh

# @include ../common/find_files.sh

# @include tree.sh

main() {
    parse_args "$@"

    if [ ${#args[@]} -eq 0 ]; then
        print_usage
        exit 1
    fi

    directory="${args[0]}"
    extensions=("${args[@]:1}")

    require_python
    resolve_target_dir
    find_ignore_file
    create_tmp_dir
    find_files

    if [ ${#found_files[@]} -eq 0 ]; then
        echo "Warning: No matching files found in '$directory'." >&2
        return 0
    fi
    print_tree
}

main "$@"
