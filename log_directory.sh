#!/bin/bash

# Initialize variables
sort_top=false
show_tree=false
full_path=false
excludes=()
args=()
ignore_file_arg=""

# Parse arguments to handle flags and exclusions anywhere in the command
while [[ $# -gt 0 ]]; do
    case "$1" in
        -s|--sort-top)
            sort_top=true
            shift
            ;;
        -t|--tree)
            show_tree=true
            shift
            ;;
        -p|--full-path)
            full_path=true
            shift
            ;;
        -e|--exclude)
            if [[ -n "$2" ]]; then
                excludes+=("$2")
                shift 2
            else
                echo "Error: $1 requires a pattern argument." >&2
                exit 1
            fi
            ;;
        -i|--ignore-file)
            if [[ -n "$2" ]]; then
                ignore_file_arg="$2"
                shift 2
            else
                echo "Error: $1 requires a file path argument." >&2
                exit 1
            fi
            ;;
        *)
            args+=("$1")
            shift
            ;;
    esac
done

# Restore remaining positional parameters
set -- "${args[@]}"

# Check if at least two arguments are provided
if [ $# -lt 2 ]; then
    echo "Usage: $0 [-s|--sort-top] [-t|--tree] [-p|--full-path] [-e|--exclude <pattern>] [-i|--ignore-file <path>] <directory> <extension1> [extension2] ..."
    echo "  -s, --sort-top:           Recursively find all files, but process them ordered by size (largest first)."
    echo "  -t, --tree:               Include a visual tree of the filtered files at the start of the output."
    echo "  -p, --full-path:          Print the absolute path in the header of each file block."
    echo "  -e, --exclude <pattern>:  Excludes files or directories containing this pattern."
    echo "  -i, --ignore-file <path>: Path to a .logignore file. Defaults to <directory>/.logignore or ./.logignore."
    exit 1
fi

# Get the directory path from the first argument
directory="$1"
shift

# Determine the .logignore file to use
ignore_file=""
if [[ -n "$ignore_file_arg" ]]; then
    if [[ -f "$ignore_file_arg" ]]; then
        ignore_file="$ignore_file_arg"
    else
        echo "Warning: Ignore file '$ignore_file_arg' not found. Continuing without it." >&2
    fi
elif [[ -f "$directory/.logignore" ]]; then
    ignore_file="$directory/.logignore"
elif [[ -f ".logignore" ]]; then
    ignore_file=".logignore"
fi

# Parse the ignore file if one was found
if [[ -n "$ignore_file" && -r "$ignore_file" ]]; then
    # read trims leading/trailing whitespace automatically because we omit IFS=
    while read -r line || [[ -n "$line" ]]; do
        # Strip carriage returns (for Windows compatibility)
        line="${line//$'\r'/}"
        
        # Skip empty lines and lines starting with '#'
        if [[ -z "$line" || "$line" == \#* ]]; then
            continue
        fi
        
        # Strip trailing slashes (so "node_modules/" becomes "node_modules" for the find command)
        line="${line%/}"
        
        # Append to our excludes array
        excludes+=("$line")
    done < "$ignore_file"
fi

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
    local file="$1"
    local display_path="$file"
    
    if [ "$full_path" = true ]; then
        display_path=$(get_full_path "$file")
    fi

    local extension="${file##*.}"
    local fence="\`\`\`"

    # If the file is a markdown file, use 4 backticks as the fence
    # to allow 3-backtick blocks inside the file to display correctly.
    if [[ "$extension" == "md" ]]; then
        fence="\`\`\`\`"
    fi

    echo "\`$display_path\`:"
    echo ""
    echo "$fence$extension"
    cat "$file"
    echo ""
    echo "$fence"
    echo ""
}

# -----------------------------------------------------------------------------
# CREATE TEMPORARY PYTHON HELPER SCRIPT
# This avoids nested quoting and parser bugs inside the shell environment.
# -----------------------------------------------------------------------------
PYTHON_HELPER=$(mktemp 2>/dev/null || mktemp -t 'log_dir_helper')
trap 'rm -f "$PYTHON_HELPER"' EXIT

cat << 'EOF' > "$PYTHON_HELPER"
import sys
import os

def build_trie(paths, root_name=None):
    trie = {}
    unique_dirs = set()
    for path in paths:
        if root_name:
            rel_path = os.path.relpath(path, root_name)
            if rel_path == ".":
                continue
            parts = rel_path.split(os.sep)
            # Track unique directory paths
            for i in range(1, len(parts)):
                unique_dirs.add(os.sep.join(parts[:i]))
        else:
            parts = path.split(os.sep)
            
        current = trie
        for i, part in enumerate(parts):
            if i == len(parts) - 1 and not root_name:
                current[part] = path
            else:
                current = current.setdefault(part, {})
    return trie, unique_dirs

def get_sorted_paths(node):
    dirs = []
    files = []
    for k, v in node.items():
        if isinstance(v, dict):
            dirs.append(k)
        else:
            files.append(k)
    dirs.sort(key=lambda s: s.lower())
    files.sort(key=lambda s: s.lower())
    
    result = []
    for d in dirs:
        result.extend(get_sorted_paths(node[d]))
    for f in files:
        result.append(node[f])
    return result

def print_tree(node, prefix="", is_root=True, name=""):
    if is_root:
        print(name)
        print_tree(node, prefix="", is_root=False)
    else:
        # Sort directories (non-empty dicts) first, then files
        items = sorted(node.keys(), key=lambda k: (0 if node[k] else 1, k.lower()))
        for i, key in enumerate(items):
            is_last = (i == len(items) - 1)
            connector = "└── " if is_last else "├── "
            print(f"{prefix}{connector}{key}")
            if node[key]:
                new_prefix = prefix + ("    " if is_last else "│   ")
                print_tree(node[key], new_prefix, is_root=False)

def main():
    if len(sys.argv) < 2:
        sys.exit(1)
        
    mode = sys.argv[1]
    paths = [line.strip() for line in sys.stdin if line.strip()]
    
    if mode == "--sort":
        trie, _ = build_trie(paths)
        for p in get_sorted_paths(trie):
            print(p)
    elif mode == "--tree":
        root_name = sys.argv[2] if len(sys.argv) > 2 else "."
        trie, unique_dirs = build_trie(paths, root_name)
        print_tree(trie, name=root_name)
        
        dir_count = len(unique_dirs)
        file_count = len(paths)
        dir_label = "directory" if dir_count == 1 else "directories"
        file_label = "file" if file_count == 1 else "files"
        print(f"\n{dir_count} {dir_label}, {file_count} {file_label}")

if __name__ == "__main__":
    main()
EOF
# -----------------------------------------------------------------------------

# Helper function to sort files (directories first, then files)
sort_files_dir_first() {
    if command -v python3 >/dev/null 2>&1; then
        python3 "$PYTHON_HELPER" --sort
    else
        # Fallback to standard alphabetical sort if Python is not available
        sort
    fi
}

# Construct find command arguments safely using a Bash array
find_args=("$directory" "-type" "f")

# Construct extension grouping
ext_args=()
first=true
for ext in "$@"; do
    if [ "$first" = true ]; then
        ext_args+=("-name" "*$ext")
        first=false
    else
        ext_args+=("-o" "-name" "*$ext")
    fi
done

# Add grouping parenthesis for the extensions
find_args+=("(" "${ext_args[@]}" ")")

# Append negative path constraints for exclusions
for exc in "${excludes[@]}"; do
    find_args+=("-not" "-path" "*$exc*")
done

# Execute find safely and collect matching files into an array
files=()
if [ "$sort_top" = true ]; then
    while IFS= read -r file; do
        [[ -n "$file" ]] && files+=("$file")
    done < <(find "${find_args[@]}" -printf "%s\t%p\n" | sort -nr | cut -f2-)
else
    while IFS= read -r file; do
        [[ -n "$file" ]] && files+=("$file")
    done < <(find "${find_args[@]}" | sort_files_dir_first)
fi

# 1. Output visual tree representation if requested
if [ "$show_tree" = true ] && [ ${#files[@]} -gt 0 ]; then
    if ! command -v python3 >/dev/null 2>&1; then
        echo "Error: Python 3 is required to generate the tree view but was not found." >&2
        exit 1
    fi

    echo "\`\`\`text"
    printf '%s\n' "${files[@]}" | python3 "$PYTHON_HELPER" --tree "$directory"
    echo "\`\`\`"
    echo ""
fi

# 2. Output file contents
for file in "${files[@]}"; do
    print_file_content "$file"
done
