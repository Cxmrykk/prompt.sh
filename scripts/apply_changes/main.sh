#!/usr/bin/env bash

# Abort on unhandled errors and on any failing stage of a pipeline.
# (pipefail alone does nothing without -e.)
set -eo pipefail

# @include ../common/clipboard.sh

# @include ../common/ends_with_newline.sh

# @include clipboard.sh

# @include parser.sh

# @include targets.sh

# @include edits.sh

# @include edit_targets.sh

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
    load_skipped_blocks
    load_cleanup_commands

    if [ -f "$TMP_DIR/map.txt" ] || [ -f "$TMP_DIR/edits.txt" ]; then
        load_raw_targets
        load_edit_targets
        classify_targets
        classify_edits
        print_warnings

        # Exit if nothing valid was found
        if [ ${#overwrite_targets[@]} -eq 0 ] && [ ${#new_targets[@]} -eq 0 ] &&
            [ ${#edit_targets[@]} -eq 0 ]; then
            echo "Error: No valid files to process."
            exit 1
        fi

        print_summary
        if confirm_changes; then
            write_files
            print_result
        else
            echo "No files were changed."
        fi
    else
        print_notes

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
