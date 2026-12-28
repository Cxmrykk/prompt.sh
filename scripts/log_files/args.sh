# Command-line options and their defaults
full_path=false
files_to_process=()

print_usage() {
    echo "Usage: $0 [-p|--full-path] <file1> [file2] ..."
    echo "Logs the content of specified files with syntax highlighting."
    echo "  -p, --full-path:          Print the absolute path in the header of each file block."
}

# Parse arguments to support flags and files mixed or in order
parse_args() {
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
}
