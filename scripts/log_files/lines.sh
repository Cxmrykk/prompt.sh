# Parse the list given with --lines and select lines of a file with it

# Requested ranges as "<start> <end>", in the order they were given
line_ranges=()

# Stands for the end of the file. No file has this many lines, and it is small
# enough for Bash arithmetic.
max_line=999999999999999

# Print a string of digits as a number without leading zeros, limited to
# max_line
to_line_number() {
    local digits="$1"

    while [[ "$digits" == 0?* ]]; do
        digits="${digits#0}"
    done
    if [ "${#digits}" -gt "${#max_line}" ]; then
        digits="$max_line"
    fi
    echo "$digits"
}

# Add a single item of the list to line_ranges
parse_line_range() {
    local range_re='^([0-9]+)(-([0-9]*))?$'
    local no_start_re='^-[0-9]+$'
    local start dash end

    if [[ "$1" =~ $no_start_re ]]; then
        echo "Error: Invalid range '$1'. Use '1$1' for the first ${1#-} lines." >&2
        exit 1
    fi
    if [[ ! "$1" =~ $range_re ]]; then
        echo "Error: Invalid range '$1'. Use for example 282, 1-100, 400- or 1-3,120-122." >&2
        exit 1
    fi

    start="${BASH_REMATCH[1]}"
    dash="${BASH_REMATCH[2]}"
    end="${BASH_REMATCH[3]}"

    start=$(to_line_number "$start")
    if [ -z "$dash" ]; then
        end="$start"
    elif [ -z "$end" ]; then
        end="$max_line"
    else
        end=$(to_line_number "$end")
    fi

    if [ "$start" -lt 1 ]; then
        echo "Error: Invalid range '$1'. Lines start at 1." >&2
        exit 1
    fi
    if [ "$end" -lt "$start" ]; then
        echo "Error: Invalid range '$1'. The start is after the end." >&2
        exit 1
    fi
    line_ranges+=("$start $end")
}

# Split a comma-separated list. Empty items are kept, so that they are rejected.
parse_line_list() {
    local rest="$1,"

    while [ -n "$rest" ]; do
        parse_line_range "${rest%%,*}"
        rest="${rest#*,}"
    done
}

count_lines() {
    local count

    count=$(wc -l < "$1")
    # wc does not count a last line without a newline
    if [ -s "$1" ] && ! ends_with_newline "$1"; then
        count=$((count + 1))
    fi
    # The arithmetic drops the padding that some versions of wc add
    echo "$((count))"
}

# Print the requested ranges for a file with the given number of lines, as
# "<start> <end>". They are sorted, clamped and joined where possible.
select_line_ranges() {
    local total="$1"
    local joined_start=""
    local joined_end=""
    local start end

    while read -r start end; do
        if [ "$start" -gt "$total" ]; then
            break
        fi
        if [ "$end" -gt "$total" ]; then
            end="$total"
        fi

        if [ -z "$joined_start" ]; then
            joined_start="$start"
            joined_end="$end"
        elif [ "$start" -le $((joined_end + 1)) ]; then
            if [ "$end" -gt "$joined_end" ]; then
                joined_end="$end"
            fi
        else
            echo "$joined_start $joined_end"
            joined_start="$start"
            joined_end="$end"
        fi
    done < <(printf '%s\n' "${line_ranges[@]}" | sort -n)

    if [ -n "$joined_start" ]; then
        echo "$joined_start $joined_end"
    fi
}

# Print some lines of a file exactly, always ending with a newline.
# Usage: print_line_range <file> <start> <end> <total>
print_line_range() {
    head -n "$3" < "$1" | tail -n "+$2"

    if [ "$3" -eq "$4" ] && ! ends_with_newline "$1"; then
        echo ""
    fi
}
