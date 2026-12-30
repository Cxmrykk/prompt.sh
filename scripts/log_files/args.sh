# Command-line options and their defaults
full_path=false
files_to_process=()

print_usage() {
    echo "Usage: ${0##*/} [-p|--full-path] [-l|--lines <list>] [--usage] [-h|--help] <file1> [file2] ..."
    echo "Logs the content of specified files with syntax highlighting."
    echo "  -p, --full-path:          Print the absolute path in the header of each file block."
    echo "  -l, --lines <list>:       Print only these lines of a single file, e.g. 282, 1-100, 400- or 1-3,120-122."
    echo "  --usage:                  Print this help as a Markdown code block, for use in a prompt."
    echo "  -h, --help:               Show this help."
}

# Parse arguments to support flags and files mixed or in order
parse_args() {
    while [[ $# -gt 0 ]]; do
        case "$1" in
            -p|--full-path)
                full_path=true
                shift
                ;;
            -l|--lines)
                if [[ $# -lt 2 ]]; then
                    echo "Error: $1 requires a list of lines." >&2
                    exit 1
                fi
                parse_line_list "$2"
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
}
