# Choose a code fence that does not clash with the text it goes around.
#
# Prints three backticks, or tildes if the text contains three backticks. There
# are three tildes, or one more than the longest run of them in the text.
#
# This has to work in any awk (gawk, mawk, BusyBox, macOS).

BEGIN {
    has_backticks = 0
    longest = 2    # Longest run of tildes that matters
}

/```/ {
    has_backticks = 1
}

{
    line = $0
    while (match(line, /~~~+/)) {
        if (RLENGTH > longest) longest = RLENGTH
        line = substr(line, RSTART + RLENGTH)
    }
}

END {
    if (has_backticks) {
        fence = ""
        for (i = 0; i <= longest; i++) fence = fence "~"
    } else {
        fence = "```"
    }
    print fence
}
