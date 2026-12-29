# Load the edit blocks found by the parser and check them against their files.
# These arrays are declared at file scope so every function can share them.
declare -a raw_edit_targets=()
declare -a raw_edit_tmps=()
declare -a edit_targets=()
declare -a edit_results=()    # Files with the complete new contents
declare -a edit_labels=()     # Descriptions for the summary
declare -a failed_edits=()    # Paths with the reason

load_edit_targets() {
    local target tmp

    if [ ! -f "$TMP_DIR/edits.txt" ]; then
        return 0
    fi

    while IFS="|" read -r target tmp; do
        raw_edit_targets+=("$(expand_home "$target")")
        raw_edit_tmps+=("$tmp")
    done < "$TMP_DIR/edits.txt"
}

# Check whether there are edit blocks for a file
has_edits() {
    local edit_target

    for edit_target in "${raw_edit_targets[@]}"; do
        if is_same_file "$1" "$edit_target"; then
            return 0
        fi
    done
    return 1
}

# Check whether there are full blocks for a file
has_full_block() {
    local full_target

    for full_target in "${raw_targets[@]}"; do
        if is_same_file "$1" "$full_target"; then
            return 0
        fi
    done
    return 1
}

# Check whether an earlier edit block has the same file as the one at the
# given index
is_repeated_edit() {
    local i

    for ((i = 0; i < $1; i++)); do
        if is_same_file "${raw_edit_targets[$i]}" "${raw_edit_targets[$1]}"; then
            return 0
        fi
    done
    return 1
}

# Try all edits of a file, and add it to either edit_targets or failed_edits.
# Usage: check_edits <file> <result file>
check_edits() {
    local target="$1"
    local result="$2"
    local blocks=()
    local status=0
    local i count

    if [ ! -f "$target" ]; then
        failed_edits+=("$target: the file does not exist")
        return 0
    fi
    if [ ! -r "$target" ]; then
        failed_edits+=("$target: the file is not readable")
        return 0
    fi

    for i in "${!raw_edit_targets[@]}"; do
        if is_same_file "$target" "${raw_edit_targets[$i]}"; then
            blocks+=("${raw_edit_tmps[$i]}")
        fi
    done

    apply_edits "$target" "$result" "${blocks[@]}" || status=$?
    case "$status" in
        0)
            count=$(count_edits "${blocks[@]}")
            edit_targets+=("$target")
            edit_results+=("$result")
            if [ "$count" -eq 1 ]; then
                edit_labels+=("$target (1 edit)")
            else
                edit_labels+=("$target ($count edits)")
            fi
            ;;
        1)
            failed_edits+=("$target: $(cat "$result")")
            ;;
        *)
            failed_edits+=("$target: the edits could not be checked")
            ;;
    esac
}

classify_edits() {
    local i target

    for i in "${!raw_edit_targets[@]}"; do
        target="${raw_edit_targets[$i]}"

        # All edits of a file are handled together with the first ones
        if is_repeated_edit "$i"; then
            continue
        fi

        # Security: Prevent path traversal (absolute paths are allowed)
        if [[ "$target" == *../* ]]; then
            invalid_targets+=("$target")
            continue
        fi

        if has_full_block "$target"; then
            failed_edits+=("$target: the reply has both edits and a full block for this file")
            continue
        fi

        check_edits "$target" "$TMP_DIR/edited.$i"
    done
}
