# Load the parser's results and sort them into categories.
# These arrays are declared at file scope so every function can share them.
declare -a empty_targets=()
declare -a skipped_blocks=()
declare -a raw_targets=()
declare -a raw_tmps=()
declare -a overwrite_targets=()
declare -a overwrite_tmps=()
declare -a new_targets=()
declare -a new_tmps=()
declare -a invalid_targets=()
declare -a duplicate_targets=()

# Targets whose code block contained only a path header
load_empty_targets() {
    local line

    if [ ! -f "$TMP_DIR/empty.txt" ]; then
        return 0
    fi

    while IFS= read -r line; do
        if [ -n "$line" ]; then
            empty_targets+=("$line")
        fi
    done < "$TMP_DIR/empty.txt"
}

# Descriptions of blocks that are not applied, such as copied excerpts
load_skipped_blocks() {
    local line

    if [ ! -f "$TMP_DIR/skipped.txt" ]; then
        return 0
    fi

    while IFS= read -r line; do
        skipped_blocks+=("$line")
    done < "$TMP_DIR/skipped.txt"
}

# Expand leading ~ to the home directory absolute path
expand_home() {
    local target="$1"

    if [[ "$target" == "~"* ]]; then
        target="$HOME${target:1}"
    fi
    printf '%s\n' "$target"
}

# Check whether two paths lead to the same file, even if they are written
# differently. Files that don't exist yet are compared by path only.
is_same_file() {
    [ "$1" = "$2" ] || [ "$1" -ef "$2" ]
}

# Collect the raw mapping first so duplicates can be resolved before writing.
load_raw_targets() {
    local target tmp

    if [ ! -f "$TMP_DIR/map.txt" ]; then
        return 0
    fi

    while IFS="|" read -r target tmp; do
        if [ -z "$target" ]; then
            continue
        fi
        raw_targets+=("$(expand_home "$target")")
        raw_tmps+=("$tmp")
    done < "$TMP_DIR/map.txt"
}

# Check whether the target at the given index appears again further on
is_repeated_later() {
    local target="${raw_targets[$1]}"
    local i

    for ((i = $1 + 1; i < ${#raw_targets[@]}; i++)); do
        if [ "${raw_targets[$i]}" = "$target" ]; then
            return 0
        fi
    done
    return 1
}

classify_targets() {
    local i target tmp

    for i in "${!raw_targets[@]}"; do
        target="${raw_targets[$i]}"
        tmp="${raw_tmps[$i]}"

        # Security: Prevent path traversal (absolute paths are allowed)
        if [[ "$target" == *../* ]]; then
            invalid_targets+=("$target")
            continue
        fi

        # A file with both edits and a full block is reported with the edits
        if has_edits "$target"; then
            continue
        fi

        # Skip all but the final block for a repeated path (later blocks win)
        if is_repeated_later "$i"; then
            duplicate_targets+=("$target")
            continue
        fi

        if [ -f "$target" ]; then
            overwrite_targets+=("$target")
            overwrite_tmps+=("$tmp")
        else
            new_targets+=("$target")
            new_tmps+=("$tmp")
        fi
    done
}
