# Apply search/replace edits to a file.
#
# Reads the edit blocks first and then the original file. Every edit is
# matched against the original, never against the result of another edit.
#
# Prints the new contents, or the reason if the edits are not valid. In that
# case the exit status is 1.
#
# This has to work in any awk (gawk, mawk, BusyBox, macOS).
#
# Expects: block_count    number of input files that are edit blocks (via -v)
#          final_newline  1 if the original ends with a newline (via -v)

BEGIN {
    # Line endings are always printed explicitly
    ORS = ""

    SEARCH_MARKER = "<<<<<<< SEARCH"
    DIVIDER = "======="
    REPLACE_MARKER = ">>>>>>> REPLACE"

    section = "outside"    # Or "search" or "replace"
    file_index = 0
    edit_count = 0
    line_count = 0
    reason = ""
    has_pending = 0
}

# Only the first problem is reported
function fail(text) {
    if (reason == "") reason = text
}

# Return the marker that a line consists of, or "" if it is not a marker
function get_marker(s) {
    sub(/[ \t]+$/, "", s)
    if (s == SEARCH_MARKER || s == DIVIDER || s == REPLACE_MARKER) return s
    return ""
}

# Edits cannot continue in the next block
function check_edit_is_complete() {
    if (section == "search")
        fail("edit " edit_count " has no \"" DIVIDER "\" line")
    else if (section == "replace")
        fail("edit " edit_count " has no \"" REPLACE_MARKER "\" line")
}

function parse_edit_line(s,   marker) {
    marker = get_marker(s)

    if (section == "outside") {
        if (marker == SEARCH_MARKER) {
            edit_count++
            search_size[edit_count] = 0
            replace_size[edit_count] = 0
            section = "search"
        }
        else if (marker != "")
            fail("\"" marker "\" line outside of an edit")
        else if (s !~ /^[ \t]*$/)
            fail("text outside of an edit: \"" s "\"")
    }
    else if (marker == "") {
        # Appending "" makes awk treat text that looks like a number as text
        if (section == "search")
            search_line[edit_count, ++search_size[edit_count]] = s ""
        else
            replace_line[edit_count, ++replace_size[edit_count]] = s ""
    }
    else if (section == "search" && marker == DIVIDER)
        section = "replace"
    else if (section == "replace" && marker == REPLACE_MARKER)
        section = "outside"
    else
        fail("unexpected \"" marker "\" line in edit " edit_count)
}

# The parser removed the carriage returns from the edits, so they are kept
# apart from the text here too
function store_file_line(s,   has_cr) {
    has_cr = sub(/\r$/, "", s)
    line_count++
    file_line[line_count] = s ""
    file_eol[line_count] = has_cr ? "\r\n" : "\n"
}

# Check whether the search text of an edit is found at the given line
function matches_at(edit, start,   i) {
    for (i = 1; i <= search_size[edit]; i++) {
        if ((file_line[start + i - 1] "") != (search_line[edit, i] "")) return 0
    }
    return 1
}

# Find the only match of an edit and claim its lines
function locate_edit(edit,   start, last_start, found, i) {
    if (search_size[edit] == 0) {
        fail("the search text of edit " edit " is empty")
        return
    }

    found = 0
    last_start = line_count - search_size[edit] + 1
    for (i = 1; i <= last_start && found < 2; i++) {
        if (matches_at(edit, i)) {
            found++
            start = i
        }
    }

    if (found != 1) {
        fail("the search text of edit " edit " was found " \
            (found ? "more than once" : "nowhere") \
            ", starting with \"" search_line[edit, 1] "\"")
        return
    }

    for (i = start; i < start + search_size[edit]; i++) {
        if (i in line_owner) {
            fail("edits " line_owner[i] " and " edit " overlap")
            return
        }
        line_owner[i] = edit
    }
}

# Print a line once it is known whether another one follows
function put_line(text, eol) {
    if (has_pending) print pending_text pending_eol
    pending_text = text
    pending_eol = eol
    has_pending = 1
}

function print_result(   i, j, edit) {
    # An unterminated last line has no line ending to take over
    if (final_newline != 1 && line_count > 1)
        file_eol[line_count] = file_eol[line_count - 1]

    i = 1
    while (i <= line_count) {
        if (i in line_owner) {
            edit = line_owner[i]
            for (j = 1; j <= replace_size[edit]; j++)
                put_line(replace_line[edit, j], file_eol[i])
            i += search_size[edit]
        } else {
            put_line(file_line[i], file_eol[i])
            i++
        }
    }

    if (has_pending) {
        print pending_text
        if (final_newline == 1) print pending_eol
    }
}

FNR == 1 {
    file_index++
    check_edit_is_complete()
}

reason != "" {
    exit
}

file_index > block_count {
    store_file_line($0)
    next
}

{
    parse_edit_line($0)
}

END {
    # Needed here too, because the original may be empty
    check_edit_is_complete()

    for (e = 1; e <= edit_count && reason == ""; e++) locate_edit(e)

    if (reason != "") {
        print reason "\n"
        exit 1
    }
    print_result()
}
