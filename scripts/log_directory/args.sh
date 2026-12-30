# Command-line options and their defaults
sort_top=false
full_path=false
excludes=()
excluded_files=()
args=()
ignore_file_arg=""

print_usage() {
    echo "Usage: ${0##*/} [-s|--sort-top] [-p|--full-path] [-e|--exclude <pattern>] [-i|--ignore-file <path>] [--usage] [-h|--help] <directory> <extension1> [extension2] ... [-x|--exclude-files [file] ...]"
    echo "Logs the content of all files in a directory that have one of the extensions, including subdirectories."
    echo "Files matched by the project's prompt/.logignore are left out."
    echo "  -s, --sort-top:           Recursively find all files, but process them ordered by size (largest first)."
    echo "  -p, --full-path:          Print the absolute path in the header of each file block."
    echo "  -e, --exclude <pattern>:  Excludes files or directories matching this .gitignore pattern. Can be repeated."
    echo "  -i, --ignore-file <path>: Use this ignore file instead of the project's prompt/.logignore."
    echo "  --usage:                  Print this help as a Markdown code block, for use in a prompt."
    echo "  -h, --help:               Show this help."
    echo "  -x, --exclude-files:      Excludes the files given in all remaining arguments. Must come last."
    echo "                            These are exact paths relative to the current directory, not patterns."
}

# Handle flags and exclusions anywhere in the command.
# Positional arguments are collected in the args array.
parse_args() {
    while [[ $# -gt 0 ]]; do
        case "$1" in
            -s|--sort-top)
                sort_top=true
                shift
                ;;
            -t|--tree)
                # Older prompt.sh files may still use this
                echo "Error: $1 was removed. Use the log_tree command instead." >&2
                exit 1
                ;;
            -g|--gitignore)
                # Older prompt.sh files may still use this
                echo "Error: $1 was removed. Run 'init_prompt -r .logignore -r prompt.sh' to copy .gitignore to prompt/.logignore and update prompt.sh." >&2
                exit 1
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
            --usage)
                print_usage_block
                exit 0
                ;;
            -h|--help)
                print_usage
                exit 0
                ;;
            -x|--exclude-files)
                # Takes everything that is left, which may be nothing
                shift
                excluded_files+=("$@")
                break
                ;;
            *)
                args+=("$1")
                shift
                ;;
        esac
    done
}

