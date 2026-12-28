#!/bin/bash

# Initialize variables
full_path=false
files_to_process=()

# Helper function to resolve absolute path
get_full_path() {
    if command -v realpath >/dev/null 2>&1; then
        realpath "$1"
    elif command -v readlink >/dev/null 2>&1; then
        readlink -f "$1"
    else
        # Simple manual resolution fallback
        if [[ "$1" = /* ]]; then
            echo "$1"
        else
            echo "$PWD/$1"
        fi
    fi
}

# Function to print file content with syntax highlighting
print_file_content() {
    local file_path="$1"
    local display_path="$file_path"
    
    if [ "$full_path" = true ]; then
        display_path=$(get_full_path "$file_path")
    fi

    local extension="${file_path##*.}"
    local fence="\`\`\`"

    # Determine extension logic
    if [[ "$file_path" != *.* && "$file_path" == "$extension" ]]; then
        : 
    elif [[ "$file_path" == .* && "$extension" == "${file_path#.}" ]]; then
        : 
    elif [[ "$extension" == "" ]]; then
        extension="txt"
    fi

    # SPECIAL HANDLING FOR MARKDOWN
    # If the file is .md, use 4 backticks so 3-backtick blocks inside the file don't break the log
    if [[ "$extension" == "md" ]]; then
        fence="\`\`\`\`"
    fi

    echo "\`$display_path\`:"
    echo ""
    echo "$fence$extension"
    cat "$file_path" 
    echo ""
    echo "$fence"
    echo ""
}

# Parse arguments to support flags and files mixed or in order
while [[ $# -gt 0 ]]; do
    case "$1" in
        -p|--full-path)
            full_path=true
            shift
            ;;
        --)
            shift
            files_to_process+=("$@")
            break
            ;;
        *)
            files_to_process+=("$1")
            shift
            ;;
    esac
done

# Check if at least one file argument is provided
if [ ${#files_to_process[@]} -eq 0 ]; then
    echo "Usage: $0 [-p|--full-path] <file1> [file2] ..."
    echo "Logs the content of specified files with syntax highlighting."
    echo "  -p, --full-path:          Print the absolute path in the header of each file block."
    exit 1
fi

# Process each file argument
for file_to_log in "${files_to_process[@]}"; do
    if [ -f "$file_to_log" ]; then
        if [ -r "$file_to_log" ]; then
            print_file_content "$file_to_log"
        else
            echo "Warning: File '$file_to_log' is not readable. Skipping." >&2
        fi
    else
        echo "Warning: File '$file_to_log' not found or is not a regular file. Skipping." >&2
    fi
done
