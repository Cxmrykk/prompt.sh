# Load the parser's results and sort them into categories.
# These arrays are declared at file scope so every function can share them.
declare -a empty_targets=()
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

# Collect the raw mapping first so duplicates can be resolved before writing.
load_raw_targets() {
    local target tmp

    while IFS="|" read -r target tmp; do
        if [ -z "$target" ]; then
            continue
        fi
        # Expand leading ~ to the home directory absolute path
        if [[ "$target" == "~"* ]]; then
            target="$HOME${target:1}"
        fi
        raw_targets+=("$target")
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
