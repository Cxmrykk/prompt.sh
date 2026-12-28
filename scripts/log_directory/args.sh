# Command-line options and their defaults
sort_top=false
show_tree=false
full_path=false
use_gitignore=false
excludes=()
excluded_files=()
args=()
ignore_file_arg=""

print_usage() {
    echo "Usage: $0 [-s|--sort-top] [-t|--tree] [-p|--full-path] [-g|--gitignore] [-e|--exclude <pattern>] [-i|--ignore-file <path>] <directory> <extension1> [extension2] ... [-x|--exclude-files [file] ...]"
    echo "  -s, --sort-top:           Recursively find all files, but process them ordered by size (largest first)."
    echo "  -t, --tree:               Include a visual tree of the filtered files at the start of the output."
    echo "  -p, --full-path:          Print the absolute path in the header of each file block."
    echo "  -g, --gitignore:          Also leave out files matched by the project's .gitignore files."
    echo "  -e, --exclude <pattern>:  Excludes files or directories matching this .gitignore pattern. Can be repeated."
    echo "  -i, --ignore-file <path>: Use this ignore file instead of the project's prompt/.logignore."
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
                show_tree=true
                shift
                ;;
            -p|--full-path)
                full_path=true
                shift
                ;;
            -g|--gitignore)
                use_gitignore=true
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
