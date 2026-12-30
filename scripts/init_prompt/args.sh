# Command-line options and their defaults
max_size=$((150 * 1024))
dry_run=false
agent=false

# Names of the files in prompt/ to generate again
reset_files=()

print_usage() {
    echo "Usage: ${0##*/} [-a|--agent] [-r|--reset <file>] [-m|--max-size <size>] [-n|--dry-run] [-h|--help]"
    echo "Creates a prompt/ skeleton whose prompt.sh logs the files of the current directory."
    echo "  -a, --agent:              Also create agent.sh and agent.md, which ask an agent to write prompt.sh."
    echo "  -r, --reset <file>:       Generate only this file again, after making a backup. Can be repeated."
    echo "                            One of .logignore, prompt.sh, prompt.md, agent.sh, agent.md, agent or all."
    echo "  -m, --max-size <size>:    Comment out files larger than this, e.g. 90000, 150KB or 2MB. Default: 150KB."
    echo "  -n, --dry-run:            Print the generated prompt.sh, or the files given with -r, without writing anything."
    echo "  -h, --help:               Show this help."
}

# Set max_size in bytes from a number with an optional K, M or G unit
parse_max_size() {
    local size_re='^([0-9]+)([KkMmGg]?)[Bb]?$'
    local number

    if [[ ! "$1" =~ $size_re ]]; then
        echo "Error: Invalid size '$1'. Use for example 90000, 150KB or 2MB." >&2
        exit 1
    fi

    # Force base 10, so that leading zeros do not mean octal
    number=$((10#${BASH_REMATCH[1]}))
    case "${BASH_REMATCH[2]}" in
        K|k) max_size=$((number * 1024)) ;;
        M|m) max_size=$((number * 1024 * 1024)) ;;
        G|g) max_size=$((number * 1024 * 1024 * 1024)) ;;
        *) max_size=$number ;;
    esac
}

# Add a file or group of files to reset_files
parse_reset() {
    local name="${1#prompt/}"

    case "$name" in
        .logignore|prompt.sh|prompt.md|agent.sh|agent.md)
            reset_files+=("$name")
            ;;
        agent)
            reset_files+=(agent.sh agent.md)
            ;;
        all)
            reset_files+=(.logignore prompt.sh prompt.md)
            # The agent files are optional
            for name in agent.sh agent.md; do
                if [ -e "prompt/$name" ]; then
                    reset_files+=("$name")
                fi
            done
            ;;
        *)
            echo "Error: Cannot reset '$1'. Use .logignore, prompt.sh, prompt.md, agent.sh, agent.md, agent or all." >&2
            exit 1
            ;;
    esac
}

parse_args() {
    while [[ $# -gt 0 ]]; do
        case "$1" in
            -a|--agent)
                agent=true
                shift
                ;;
            -r|--reset)
                if [[ -z "$2" ]]; then
                    echo "Error: $1 requires a file argument." >&2
                    exit 1
                fi
                parse_reset "$2"
                shift 2
                ;;
            -m|--max-size)
                if [[ -z "$2" ]]; then
                    echo "Error: $1 requires a size argument." >&2
                    exit 1
                fi
                parse_max_size "$2"
                shift 2
                ;;
            -f|--force)
                echo "Error: $1 was removed. Use '-r prompt.sh' instead." >&2
                exit 1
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

# Check whether a file was given with --reset
is_reset() {
    local name

    for name in "${reset_files[@]}"; do
        if [ "$name" = "$1" ]; then
            return 0
        fi
    done
    return 1
}

