#!/usr/bin/env bash

# Abort on unhandled errors and on any failing stage of a pipeline.
# (pipefail alone does nothing without -e.)
set -eo pipefail

# @include ../common/clipboard.sh

# @include clipboard.sh

# @include parser.sh

# @include targets.sh

# @include report.sh

# @include write.sh

# @include cleanup_commands.sh

# @include cleanup_prompt.sh

# @include cleanup.sh

main() {
    TMP_DIR=$(mktemp -d)
    trap 'rm -rf "$TMP_DIR"' EXIT

    echo "Reading from clipboard..."
    parse_clipboard

    load_empty_targets
    load_cleanup_commands

    if [ -f "$TMP_DIR/map.txt" ]; then
        load_raw_targets
        classify_targets
        print_warnings

        # Exit if nothing valid was found
        if [ ${#overwrite_targets[@]} -eq 0 ] && [ ${#new_targets[@]} -eq 0 ]; then
            echo "Error: No valid files to process."
            exit 1
        fi

        print_summary
        if confirm_changes; then
            write_files
            echo ""
            echo -e "\033[1;32mSuccess! All changes applied.\033[0m"
        else
            echo "No files were changed."
        fi
    else
        print_empty_note

        if [ ${#cleanup_commands[@]} -eq 0 ]; then
            echo "Error: No valid file paths paired with code blocks were found in the clipboard."
            exit 1
        fi
        echo "No files to write, only cleanup commands."
    fi

    # Offered even if the file changes were declined
    run_cleanup
}

main "$@"
