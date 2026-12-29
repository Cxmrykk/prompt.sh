# Check whether the last line of a file is terminated. Fails for empty files.
ends_with_newline() {
    local newlines

    newlines=$(tail -c 1 < "$1" | wc -l)
    # The arithmetic drops the padding that some versions of wc add
    [ "$((newlines))" -eq 1 ]
}
