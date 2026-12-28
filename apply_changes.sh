#!/bin/bash

# Abort on unhandled errors and on any failing stage of a pipeline.
# (pipefail alone does nothing without -e; the original comment was wrong.)
set -eo pipefail

# Check for clipboard utilities
get_clipboard() {
    if command -v wl-paste >/dev/null 2>&1; then
        wl-paste
    elif command -v xclip >/dev/null 2>&1; then
        xclip -selection clipboard -o
    elif command -v pbpaste >/dev/null 2>&1; then
        pbpaste
    elif command -v xsel >/dev/null 2>&1; then
        xsel --clipboard --output
    else
        echo "Error: No clipboard utility found (wl-clipboard, xclip, xsel, pbpaste)." >&2
        exit 1
    fi
}

TMP_DIR=$(mktemp -d)
trap 'rm -rf "$TMP_DIR"' EXIT

echo "Reading from clipboard..."

# Read clipboard and process with a resilient awk state machine
get_clipboard | awk -v tmp_dir="$TMP_DIR" '
BEGIN {
    state = 0
    file_idx = 0
    target_file = ""
    header_locked = 0
    cur_idx = 0
    NOT_A_COMMENT = "\001"
}

{
    # Strip carriage returns (Windows/DOS line endings)
    sub(/\r$/, "")
}

# Helper function: Check if a string strictly looks like a valid file path
function is_path(s,   base) {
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

    # 6. Traditional file extension (e.g., ends with .py, .html, .yaml)
    if (base ~ /\.[A-Za-z0-9]{1,10}$/) return 1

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

function register_target(   t) {
    file_idx++
    cur_idx = file_idx
    tmp_file = tmp_dir "/" file_idx ".txt"
    reg_target[cur_idx] = target_file
    reg_tmp[cur_idx] = tmp_file
    reg_body[cur_idx] = 0
}

function emit(line) {
    if (cur_idx > 0) {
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

# MATCHING CODE FENCES
/^[ \t]*```+/ {
    match($0, /```+/)
    current_fence = substr($0, RSTART, RLENGTH)

    if (state == 0 || state == 1) {
        # Opening a code block
        fence = current_fence
        if (state == 0) {
            # We opened a block without finding a preceding path
            target_file = ""
        }
        state = 2
        cur_idx = 0
        reset_block_state()

        # If we have a target file, prepare the mapping
        if (target_file != "") register_target()
        next
    }
    else if (state == 2 && current_fence == fence) {
        # Closing the current code block.
        # A held shebang that was never followed by content still counts as content.
        if (has_hold) emit(hold_line)
        if (cur_idx > 0) close(tmp_file)

        # Reset state entirely
        state = 0
        target_file = ""
        header_locked = 0
        cur_idx = 0
        reset_block_state()
        next
    }
}

# STATE 0 & 1: Outside of code blocks, hunting for file paths
(state == 0 || state == 1) {
    is_header = ($0 ~ /^#+/)

    # Proactive State Clearing: If we encounter a Markdown heading,
    # we wipe any pending file path to prevent bleed-over from previous sections.
    if (is_header) {
        target_file = ""
        header_locked = 0
        state = 0
    }

    # If a path was locked in via a header, ignore conversational text completely
    if (!header_locked) {
        line = $0
        while (match(line, /`[^` \t]+`/)) {
            possible_path = substr(line, RSTART+1, RLENGTH-2)
            if (is_path(possible_path)) {
                target_file = possible_path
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
                    register_target()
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
    for (i = 1; i <= file_idx; i++) {
        if (reg_body[i] > 0)
            print reg_target[i] "|" reg_tmp[i] >> (tmp_dir "/map.txt")
        else
            print reg_target[i] >> (tmp_dir "/empty.txt")
    }
}
'

MAP_FILE="$TMP_DIR/map.txt"
EMPTY_FILE="$TMP_DIR/empty.txt"

declare -a empty_targets=()
if [ -f "$EMPTY_FILE" ]; then
    while IFS= read -r line; do
        [ -n "$line" ] && empty_targets+=("$line")
    done < "$EMPTY_FILE"
fi

if [ ! -f "$MAP_FILE" ]; then
    if [ ${#empty_targets[@]} -gt 0 ]; then
        echo -e "\033[1;33mNOTE: Skipped blocks that contained only a path header (no content):\033[0m"
        for f in "${empty_targets[@]}"; do echo "  - $f"; done
        echo ""
    fi
    echo "Error: No valid file paths paired with code blocks were found in the clipboard."
    exit 1
fi

# Collect the raw mapping first so duplicates can be resolved before writing.
declare -a raw_targets=()
declare -a raw_tmps=()

while IFS="|" read -r target tmp; do
    [ -z "$target" ] && continue
    # Expand leading ~ to the home directory absolute path
    if [[ "$target" == "~"* ]]; then
        target="${target/#\~/$HOME}"
    fi
    raw_targets+=("$target")
    raw_tmps+=("$tmp")
done < "$MAP_FILE"

# Determine the last occurrence of each target (later blocks win).
declare -A last_index=()
for i in "${!raw_targets[@]}"; do
    last_index["${raw_targets[$i]}"]=$i
done

declare -a overwrite_targets=()
declare -a overwrite_tmps=()
declare -a new_targets=()
declare -a new_tmps=()
declare -a invalid_targets=()
declare -a duplicate_targets=()

for i in "${!raw_targets[@]}"; do
    target="${raw_targets[$i]}"
    tmp="${raw_tmps[$i]}"

    # Security: Prevent path traversal (absolute paths are now allowed)
    if [[ "$target" == *../* ]]; then
        invalid_targets+=("$target")
        continue
    fi

    # Skip all but the final block for a repeated path
    if [ "${last_index[$target]}" != "$i" ]; then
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

# Display Warnings
if [ ${#invalid_targets[@]} -gt 0 ]; then
    echo -e "\033[1;31mWARNING: Ignored invalid paths (Path Traversal attempt detected):\033[0m"
    for f in "${invalid_targets[@]}"; do echo "  - $f"; done
    echo ""
fi

if [ ${#duplicate_targets[@]} -gt 0 ]; then
    echo -e "\033[1;33mWARNING: Path appeared in multiple blocks (only the LAST one will be used):\033[0m"
    for f in "${duplicate_targets[@]}"; do echo "  - $f"; done
    echo ""
fi

if [ ${#empty_targets[@]} -gt 0 ]; then
    echo -e "\033[1;33mNOTE: Skipped blocks that contained only a path header (no content):\033[0m"
    for f in "${empty_targets[@]}"; do echo "  - $f"; done
    echo ""
fi

# Exit if nothing valid was found
if [ ${#overwrite_targets[@]} -eq 0 ] && [ ${#new_targets[@]} -eq 0 ]; then
    echo "Error: No valid files to process."
    exit 1
fi

# Display Summary
if [ ${#overwrite_targets[@]} -gt 0 ]; then
    echo -e "\033[1;33mFiles to OVERWRITE:\033[0m"
    for f in "${overwrite_targets[@]}"; do echo "  - $f"; done
    echo ""
fi

if [ ${#new_targets[@]} -gt 0 ]; then
    echo -e "\033[1;32mFiles to CREATE (New):\033[0m"
    for f in "${new_targets[@]}"; do echo "  - $f"; done
    echo ""
fi

# Prompt User
read -r -p "Proceed with applying these changes? (y/n): " choice || {
    echo ""
    echo "Aborted."
    exit 1
}
if [[ ! "$choice" =~ ^[Yy]$ ]]; then
    echo "Aborted by user."
    exit 0
fi
echo ""

# Execution: Overwrite Existing
for i in "${!overwrite_targets[@]}"; do
    target="${overwrite_targets[$i]}"
    tmp="${overwrite_tmps[$i]}"
    echo "Updating: $target"
    cat "$tmp" > "$target"
done

# Execution: Create New
for i in "${!new_targets[@]}"; do
    target="${new_targets[$i]}"
    tmp="${new_tmps[$i]}"

    echo "Creating: $target"
    # Ensure the directory exists before attempting to write the file
    mkdir -p "$(dirname "$target")"
    cat "$tmp" > "$target"
done

echo ""
echo -e "\033[1;32mSuccess! All changes applied.\033[0m"