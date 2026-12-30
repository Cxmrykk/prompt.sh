# Rewrite the patterns of a .gitignore file so that they work from the project
# root instead of the directory containing the file.
#
# This has to work in any awk (gawk, mawk, BusyBox, macOS).
#
# Expects: GITIGNORE_DIR in the environment, which is the directory relative to
#          the project root, or empty for the root itself. Unlike -v, this
#          leaves backslashes alone.

# Escape the characters that have a special meaning in patterns
function escape_glob(s,   i, c, result) {
    result = ""
    for (i = 1; i <= length(s); i++) {
        c = substr(s, i, 1)
        if (index("\\*?[", c)) result = result "\\"
        result = result c
    }
    return result
}

BEGIN {
    directory = escape_glob(ENVIRON["GITIGNORE_DIR"])
}

{
    sub(/\r$/, "")
}

# Nothing to rewrite in the root, or in comments and blank lines
directory == "" || /^#/ || /^ *$/ {
    print
    next
}

{
    pattern = $0
    negation = ""
    if (pattern ~ /^!/) {
        negation = "!"
        pattern = substr(pattern, 2)
    }

    # A slash at the end does not count when looking for one
    body = pattern
    sub(/ +$/, "", body)
    sub(/\/$/, "", body)

    # Git ignores these, but with a directory in front they would match it
    if (body == "") next

    if (index(body, "/")) {
        # Relative to the directory of the .gitignore file
        sub(/^\//, "", pattern)
        print negation "/" directory "/" pattern
    } else {
        # At any depth below that directory
        print negation "/" directory "/**/" pattern
    }
}

