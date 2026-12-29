# Print the awk program that applies edits to a file.
# The include below is expanded at build time.
edits_program() {
    cat <<'AWK_PROGRAM'
# @include edits.awk
AWK_PROGRAM
}

# Write the edited contents of a file to the result file. The file itself is
# not changed. Exits with status 1 if the edits are not valid, in which case
# the result file holds the reason.
#
# Usage: apply_edits <file> <result file> <block file> [block file ...]
apply_edits() {
    local target="$1"
    local result="$2"
    local final_newline=0
    shift 2

    if ends_with_newline "$target"; then
        final_newline=1
    fi

    # The file is read from stdin, because awk would take a name containing "="
    # for an assignment. The C locale makes it compare and copy plain bytes.
    LC_ALL=C awk -v block_count="$#" -v final_newline="$final_newline" \
        "$(edits_program)" "$@" - < "$target" > "$result"
}

# Print the number of edits in the given block files, which must be valid
count_edits() {
    cat "$@" | LC_ALL=C grep -c '^<<<<<<< SEARCH[[:blank:]]*$'
}
