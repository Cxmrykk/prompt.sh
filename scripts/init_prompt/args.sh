# Command-line options and their defaults
max_size=$((150 * 1024))
force=false
dry_run=false

print_usage() {
    echo "Usage: $0 [-m|--max-size <size>] [-f|--force] [-n|--dry-run] [-h|--help]"
    echo "Creates a prompt/ skeleton whose prompt.sh logs the files of the current directory."
    echo "  -m, --max-size <size>:    Comment out files larger than this, e.g. 90000, 150KB or 2MB. Default: 150KB."
    echo "  -f, --force:              Regenerate prompt/prompt.sh if it already exists."
    echo "  -n, --dry-run:            Print the generated prompt.sh without writing anything."
    echo "  -h, --help:               Show this help."
}

# Set max_size in bytes from a number with an optional K, M or G unit
parse_max_size() {
    local size_re='^([0-9]+)([KMG]?)B?$'
    local value="${1^^}"
    local number

    if [[ ! "$value" =~ $size_re ]]; then
        echo "Error: Invalid size '$1'. Use for example 90000, 150KB or 2MB." >&2
        exit 1
    fi

    # Force base 10, so that leading zeros do not mean octal
    number=$((10#${BASH_REMATCH[1]}))
    case "${BASH_REMATCH[2]}" in
        K) max_size=$((number * 1024)) ;;
        M) max_size=$((number * 1024 * 1024)) ;;
        G) max_size=$((number * 1024 * 1024 * 1024)) ;;
        *) max_size=$number ;;
    esac
}

parse_args() {
    while [[ $# -gt 0 ]]; do
        case "$1" in
            -m|--max-size)
                if [[ -z "$2" ]]; then
                    echo "Error: $1 requires a size argument." >&2
                    exit 1
                fi
                parse_max_size "$2"
                shift 2
                ;;
            -f|--force)
                force=true
                shift
                ;;
            -n|--dry-run)
                dry_run=true
                shift
                ;;
            -h|--help)
                print_usage
                exit 0
                ;;
            *)
                echo "Error: Unknown argument '$1'." >&2
                print_usage >&2
                exit 1
                ;;
        esac
    done
}
