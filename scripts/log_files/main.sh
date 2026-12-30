#!/usr/bin/env bash

# Log the contents of the given files as Markdown code blocks.

# @include args.sh

# @include ../common/usage_block.sh

# @include ../common/get_full_path.sh

# @include ../common/ends_with_newline.sh

# @include ../common/fence.sh

# @include lines.sh

# @include output.sh

main() {
    local file_to_log

    parse_args "$@"

    # Check if at least one file argument is provided
    if [ ${#files_to_process[@]} -eq 0 ]; then
        print_usage
        exit 1
    fi

    if [ ${#line_ranges[@]} -gt 0 ] && [ ${#files_to_process[@]} -gt 1 ]; then
        echo "Error: Only one file is allowed with --lines." >&2
        exit 1
    fi

    # Process each file argument
    for file_to_log in "${files_to_process[@]}"; do
        if [ -f "$file_to_log" ]; then
            if [ ! -r "$file_to_log" ]; then
                echo "Warning: File '$file_to_log' is not readable. Skipping." >&2
            elif [ ${#line_ranges[@]} -gt 0 ]; then
                print_file_lines "$file_to_log"
            else
                print_file_content "$file_to_log"
            fi
        else
            echo "Warning: File '$file_to_log' not found or is not a regular file. Skipping." >&2
        fi
    done
}

main "$@"
