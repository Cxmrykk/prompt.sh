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
