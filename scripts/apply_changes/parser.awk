# State machine that pairs file paths with the code blocks that follow them.
#
# Shell blocks without a path are cleanup commands if they come after the last
# file, or are in a section titled "Cleanup".
#
# Blocks below a label such as "Lines 1-3:" are copies of what log_files
# printed. They are skipped, because they only contain part of a file.
#
# This has to work in any awk (gawk, mawk, BusyBox, macOS). In particular,
# older versions of mawk do not support {n,m} in regular expressions.
#
# Expects: tmp_dir (via -v)
# Writes:  <tmp_dir>/<n>.txt      contents of each captured block
#          <tmp_dir>/map.txt      "target|tmp file" for blocks with content
#          <tmp_dir>/edits.txt    "target|tmp file" for blocks with edits
#          <tmp_dir>/empty.txt    targets whose block had no content
#          <tmp_dir>/skipped.txt  descriptions of blocks that are not applied
#          <tmp_dir>/cleanup.txt  tmp files of the cleanup blocks

BEGIN {
    state = 0
    file_idx = 0
    target_file = ""
    target_is_label = 0
    header_locked = 0
    cur_idx = 0
    is_command_block = 0
    is_excerpt = 0
    excerpt_file = ""    # File that the latest excerpt belongs to
    last_text = ""       # Last non-blank line since the previous block
    cleanup_level = 0    # Heading level of the current cleanup section, or 0
    NOT_A_COMMENT = "\001"
}

{
    # Strip carriage returns (Windows/DOS line endings)
    sub(/\r$/, "")
}

# Helper function: Check if a string strictly looks like a valid file path.
# Callers rely on RSTART and RLENGTH, so this must not use match().
function is_path(s,   base, extension) {
    # 0. Reject shebang remnants and other non-path noise
    if (s ~ /^[!=<>|&$]/) return 0

    # 1. Reject if it contains spaces
    if (s ~ /[ \t]/) return 0

    # 2. Reject URLs and directories (trailing slash)
    if (s ~ /:\/\//) return 0
    if (s ~ /\/$/) return 0

    # Isolate the final path component (the file name itself)
    base = s
    sub(/.*\//, "", base)
    if (base == "" || base ~ /^\.+$/) return 0

    # 3. Whitelist common extension-less file names (case-insensitive)
    if (tolower(base) ~ /^(makefile|gnumakefile|justfile|license|licence|copying|notice|readme|changelog|authors|contributors|codeowners|version|todo|build|workspace|kconfig)$/) return 1

    # 4. Capitalised "*file" names: Dockerfile, Procfile, Gemfile, Rakefile,
    #    Jenkinsfile, Vagrantfile, Containerfile, Brewfile, Caddyfile, ...
    if (base ~ /^[A-Z][A-Za-z0-9]*file$/) return 1

    # 5. Match hidden config files (e.g., .gitignore, .env)
    if (base ~ /^\.[A-Za-z0-9_-]+$/) return 1

    # 6. Traditional file extension of up to 10 characters
    #    (e.g., ends with .py, .html, .yaml)
    if (base ~ /\.[A-Za-z0-9]+$/) {
        extension = base
        sub(/.*\./, "", extension)
        if (length(extension) <= 10) return 1
    }

    # 7. Extension-less file WITH a directory component
    #    (e.g., bin/deploy, ./run, ~/.local/bin/tool, /usr/local/bin/foo).
    #    Bare words without a slash are still rejected to avoid treating
    #    ordinary inline code like `npm` or `true` as a file.
    if (s ~ /\// && s ~ /^[A-Za-z0-9._~\/+@-]+$/ && base ~ /^[A-Za-z0-9_][A-Za-z0-9._+-]*$/ && base ~ /[A-Za-z]/) return 1

    # If it fails all the above, reject it
    return 0
}

# Strip a leading comment marker (and any matching trailing terminator).
# Returns the trimmed payload, or NOT_A_COMMENT if the line is not a comment.
function comment_payload(s,   t) {
    t = s
    sub(/^[ \t]+/, "", t)
    sub(/[ \t]+$/, "", t)

    if (t ~ /^<!--/)      { sub(/^<!--/, "", t);  sub(/-->$/, "", t) }
    else if (t ~ /^\/\*/) { sub(/^\/\*/, "", t);  sub(/\*\/$/, "", t) }
    else if (t ~ /^\/\//) { sub(/^\/\//, "", t) }
    else if (t ~ /^#/)    { sub(/^#/, "", t) }
    else if (t ~ /^--/)   { sub(/^--/, "", t) }
    else if (t ~ /^;+/)   { sub(/^;+/, "", t) }
    else if (t ~ /^%/)    { sub(/^%/, "", t) }
    else if (t ~ /^\*/)   { sub(/^\*/, "", t) }   # continuation line of a block comment
    else return NOT_A_COMMENT

    sub(/^[ \t]+/, "", t)
    sub(/[ \t]+$/, "", t)
    return t
}

# A path header is a comment line whose payload is EXACTLY one path token.
# Anything else (prose, trailing words) is rejected.
function header_path(s,   p) {
    p = comment_payload(s)
    if (p == NOT_A_COMMENT) return ""
    if (p == "") return ""
    if (p ~ /[ \t]/) return ""
    if (!is_path(p)) return ""
    return p
}

# Check whether the text after an opening fence is exactly a shell language
function is_shell_info(s) {
    s = tolower(s)
    gsub(/^[ \t]+|[ \t]+$/, "", s)
    return s ~ /^(bash|sh|shell|zsh)$/
}

# Check for the line that starts an edit. As the first line of a block, it
# means that the block holds edits instead of a whole file.
function is_search_marker(s) {
    return s ~ /^<<<<<<< SEARCH[ \t]*$/
}

# Return "lines <start>-<end>" or "line <number>" if the text is a label that
# log_files prints above an excerpt, or "" if it is not. Emphasis is ignored.
function excerpt_label(s) {
    gsub(/[*_]/, "", s)
    gsub(/^[ \t]+|[ \t]+$/, "", s)
    if (s !~ /^(Lines [0-9]+-[0-9]+|Line [0-9]+):$/) return ""
    sub(/:$/, "", s)
    return tolower(s)
}

# Check for a heading or standalone line that says "Cleanup" and little else.
# Longer titles, such as "Cleanup handling", may well be about files.
function is_cleanup_title(s) {
    if (s ~ /`/) return 0
    s = tolower(s)
    sub(/^[^a-z]+/, "", s)
    sub(/[^a-z]+$/, "", s)
    return s ~ /^clean[ -]?up([ \t(]+(commands?|steps?|optional))*$/
}

# Check whether a line does nothing but name a file: a heading with only a
# path, or a path followed by a colon. List items do not count.
function is_path_label(s) {
    gsub(/[*_ \t]/, "", s)
    return s ~ /^#+[0-9.]*`[^`]+`:?$/ || s ~ /^`[^`]+`:$/
}

# Track whether we are in a cleanup section. It ends at the next heading of
# the same or a higher level.
function update_cleanup_section(s, is_header,   level) {
    level = 7    # Below any heading, for titles that are not headings
    if (is_header) {
        match(s, /^#+/)
        level = RLENGTH
    }

    if (is_cleanup_title(s)) {
        if (!cleanup_level || level < cleanup_level) cleanup_level = level
        # A path mentioned before the section does not belong to its blocks
        clear_target()
        state = 0
    } else if (is_header && level <= cleanup_level) {
        cleanup_level = 0
    }
}

function clear_target() {
    target_file = ""
    target_is_label = 0
    header_locked = 0
}

function report_skipped(description) {
    print description > (tmp_dir "/skipped.txt")
}

# Report an excerpt. Only the first one of a file has the path above it, so
# the path is remembered for those that follow.
function report_excerpt(label) {
    if (target_file != "") excerpt_file = target_file
    if (excerpt_file != "") label = excerpt_file ", " label
    report_skipped(label " (copied excerpt)")
}

# Start capturing a block. The target is empty for possible cleanup commands,
# and for edits that lack a path.
function register_block(target) {
    file_idx++
    cur_idx = file_idx
    tmp_file = tmp_dir "/" file_idx ".txt"
    reg_target[cur_idx] = target
    reg_tmp[cur_idx] = tmp_file
    reg_body[cur_idx] = 0
    reg_edit[cur_idx] = 0
    reg_cleanup[cur_idx] = (cleanup_level > 0)
}

function emit(line) {
    if (cur_idx > 0) {
        if (reg_body[cur_idx] == 0 && is_search_marker(line)) {
            reg_edit[cur_idx] = 1
        }
        print line > tmp_file
        reg_body[cur_idx]++
    }
}

function reset_block_state() {
    line_count = 0
    header_done = 0
    eating_blanks = 0
    has_hold = 0
    hold_line = ""
}

# MATCHING CODE FENCES, made of either backticks or tildes
/^[ \t]*(```+|~~~+)/ {
    match($0, /```+|~~~+/)
    current_fence = substr($0, RSTART, RLENGTH)
    fence_info = substr($0, RSTART + RLENGTH)

    if (state == 0 || state == 1) {
        # Opening a code block
        fence = current_fence
        is_shell = is_shell_info(fence_info)
        if (state == 0) {
            # We opened a block without finding a preceding path
            target_file = ""
        }

        state = 2
        cur_idx = 0
        is_command_block = 0
        reset_block_state()

        # Excerpts are never registered, so nothing can be done with them
        block_label = excerpt_label(last_text)
        last_text = ""
        is_excerpt = (block_label != "")
        if (is_excerpt) {
            report_excerpt(block_label)
            next
        }
        excerpt_file = ""

        # In a cleanup section, a path in the text before a shell block is
        # usually a file being removed. Only a clear label makes it the target.
        if (cleanup_level && is_shell && !target_is_label) {
            target_file = ""
        }

        is_command_block = (is_shell && target_file == "")

        # If we have a target file, prepare the mapping
        if (target_file != "") register_block(target_file)
        next
    }
    else if (state == 2 && current_fence == fence) {
        # Closing the current code block.
        # A held shebang that was never followed by content still counts as content.
        if (has_hold) emit(hold_line)
        if (cur_idx > 0) close(tmp_file)

        # Reset state entirely
        state = 0
        clear_target()
        cur_idx = 0
        is_command_block = 0
        is_excerpt = 0
        last_text = ""
        reset_block_state()
        next
    }
}

# STATE 0 & 1: Outside of code blocks, hunting for file paths
(state == 0 || state == 1) {
    is_header = ($0 ~ /^#+/)

    if ($0 !~ /^[ \t]*$/) last_text = $0

    # Proactive State Clearing: If we encounter a Markdown heading,
    # we wipe any pending file path to prevent bleed-over from previous sections.
    if (is_header) {
        clear_target()
        excerpt_file = ""
        state = 0
    }

    update_cleanup_section($0, is_header)

    # If a path was locked in via a header, ignore conversational text completely
    if (!header_locked) {
        line = $0
        while (match(line, /`[^` \t]+`/)) {
            possible_path = substr(line, RSTART+1, RLENGTH-2)
            if (is_path(possible_path)) {
                target_file = possible_path
                target_is_label = is_path_label($0)
                state = 1

                # If we found this path on a header line, lock it in!
                if (is_header) {
                    header_locked = 1
                }
                break
            }
            # Advance the string to look for more backticks if the first failed
            line = substr(line, RSTART+RLENGTH)
        }
    }
}

# STATE 2: Capturing the code block
state == 2 {
    if (is_excerpt) next

    line_count++

    if (!header_done) {
        # Line 1 may be a shebang; hold it so the path comment can follow on line 2.
        if (line_count == 1 && $0 ~ /^[ \t]*#![ \t]*\//) {
            hold_line = $0
            has_hold = 1
            next
        }

        # Path header is allowed on line 1, or on line 2 if line 1 was a shebang.
        if (line_count == 1 || (line_count == 2 && has_hold)) {
            p = header_path($0)
            if (p != "") {
                # An outside path (heading/backtick) still wins as the target,
                # but the in-block header comment is stripped either way.
                if (target_file == "") {
                    target_file = p
                    register_block(target_file)
                }
                header_done = 1
                eating_blanks = 1
                if (has_hold) {
                    emit(hold_line)
                    has_hold = 0
                }
                next
            }
        }

        # No path header in this block; stop looking and release any held line.
        header_done = 1
        # Edits without a path are captured too, so that they can be reported
        if (is_command_block || (cur_idx == 0 && !has_hold && is_search_marker($0))) {
            register_block("")
        }
        if (has_hold) {
            emit(hold_line)
            has_hold = 0
        }
    }

    # Swallow the blank line(s) that separate the path header from the code.
    if (eating_blanks) {
        if ($0 ~ /^[ \t]*$/) next
        eating_blanks = 0
    }

    emit($0)
}

END {
    last_file = 0
    for (i = 1; i <= file_idx; i++) {
        if (reg_target[i] != "") last_file = i
    }

    for (i = 1; i <= file_idx; i++) {
        if (reg_target[i] == "") {
            if (reg_edit[i])
                report_skipped("Edit block without a path")
            # Shell blocks between files are usually just examples
            else if (reg_body[i] > 0 && (reg_cleanup[i] || i > last_file))
                print reg_tmp[i] >> (tmp_dir "/cleanup.txt")
        }
        else if (reg_edit[i])
            print reg_target[i] "|" reg_tmp[i] >> (tmp_dir "/edits.txt")
        else if (reg_body[i] > 0)
            print reg_target[i] "|" reg_tmp[i] >> (tmp_dir "/map.txt")
        else
            print reg_target[i] >> (tmp_dir "/empty.txt")
    }
}
