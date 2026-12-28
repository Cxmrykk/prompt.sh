# Helper function to resolve absolute path
get_full_path() {
    local resolved directory

    # Older macOS versions have no realpath, and a readlink without -f
    if resolved=$(realpath "$1" 2>/dev/null) ||
        resolved=$(readlink -f "$1" 2>/dev/null); then
        printf '%s\n' "$resolved"
        return 0
    fi

    # Resolve the directory only, which leaves a symlinked file as it is
    directory=$(CDPATH= cd -- "$(dirname -- "$1")" 2>/dev/null && pwd -P) || return 1
    printf '%s\n' "${directory%/}/${1##*/}"
}
