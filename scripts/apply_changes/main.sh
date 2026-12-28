#!/bin/bash

# Abort on unhandled errors and on any failing stage of a pipeline.
# (pipefail alone does nothing without -e.)
set -eo pipefail

# @include clipboard.sh

# @include parser.sh

# @include targets.sh

# @include report.sh

# @include write.sh

main() {
    TMP_DIR=$(mktemp -d)
    trap 'rm -rf "$TMP_DIR"' EXIT

    echo "Reading from clipboard..."
    parse_clipboard

    load_empty_targets

    if [ ! -f "$TMP_DIR/map.txt" ]; then
        print_empty_note
        echo "Error: No valid file paths paired with code blocks were found in the clipboard."
        exit 1
    fi

    load_raw_targets
    classify_targets
    print_warnings

    # Exit if nothing valid was found
    if [ ${#overwrite_targets[@]} -eq 0 ] && [ ${#new_targets[@]} -eq 0 ]; then
        echo "Error: No valid files to process."
        exit 1
    fi

    print_summary
    confirm_changes
    write_files

    echo ""
    echo -e "\033[1;32mSuccess! All changes applied.\033[0m"
}

main "$@"
