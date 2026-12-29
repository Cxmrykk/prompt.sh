# Print the awk program that extracts files from the clipboard text.
# The include below is expanded at build time.
parser_program() {
    cat <<'AWK_PROGRAM'
# @include parser.awk
AWK_PROGRAM
}

# Read clipboard and process with a resilient awk state machine.
# Writes numbered content files plus map.txt / edits.txt / empty.txt /
# skipped.txt / cleanup.txt into TMP_DIR.
parse_clipboard() {
    get_clipboard | awk -v tmp_dir="$TMP_DIR" "$(parser_program)"
}
