# Command-line options and their defaults
show_sizes=false
excludes=()
args=()
ignore_file_arg=""

print_usage() {
    echo "Usage: ${0##*/} [-s|--size] [-e|--exclude <pattern>] [-i|--ignore-file <path>] [--usage] [-h|--help] <directory> [extension1] [extension2] ..."
    echo "Prints a tree of the files in a directory, or only of those with the given extensions."
    echo "Files matched by the project's prompt/.logignore are left out."
    echo "  -s, --size:               Show the size of each file in bytes."
    echo "  -e, --exclude <pattern>:  Excludes files or directories matching this .gitignore pattern. Can be repeated."
    echo "  -i, --ignore-file <path>: Use this ignore file instead of the project's prompt/.logignore."
    echo "  --usage:                  Print this help as a Markdown code block, for use in a prompt."
    echo "  -h, --help:               Show this help."
}

# Positional arguments are collected in the args array
parse_args() {
    while [[ $# -gt 0 ]]; do
        case "$1" in
            -s|--size)
                show_sizes=true
                shift
                ;;
            -g|--gitignore)
                # Older scripts in prompt/ may still use this
                echo "Error: $1 was removed. Run 'init_prompt -r .logignore' to copy .gitignore to prompt/.logignore, and remove $1 from this command. For prompt/agent.sh, use 'init_prompt -r agent.sh'." >&2
                exit 1
                ;;
            -e|--exclude)
                if [[ -z "$2" ]]; then
                    echo "Error: $1 requires a pattern argument." >&2
                    exit 1
                fi
                excludes+=("$2")
                shift 2
                ;;
            -i|--ignore-file)
                if [[ -z "$2" ]]; then
                    echo "Error: $1 requires a file path argument." >&2
                    exit 1
                fi
                ignore_file_arg="$2"
                shift 2
                ;;
            --usage)
                print_usage_block
                exit 0
                ;;
            -h|--help)
                print_usage
                exit 0
                ;;
            -*)
                echo "Error: Unknown option '$1'." >&2
                print_usage >&2
                exit 1
                ;;
            *)
                args+=("$1")
                shift
                ;;
        esac
    done
}

