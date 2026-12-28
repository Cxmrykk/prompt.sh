#!/bin/bash

# Compile a module into a single standalone script.
#
# Usage: bundle.sh <entry file> <output file>
#
# A line consisting only of "# @include <path>" is replaced by the contents of
# that file. Paths are relative to the file containing the directive, and
# included files may include others.

set -euo pipefail

if [ $# -ne 2 ]; then
    echo "Usage: $0 <entry file> <output file>" >&2
    exit 1
fi

entry="$1"
output="$2"
include_re='^[[:space:]]*#[[:space:]]*@include[[:space:]]+([^[:space:]]+)[[:space:]]*$'

expand() {
    local file="$1"
    local dir line

    if [ ! -f "$file" ]; then
        echo "Error: '$file' not found while bundling '$entry'." >&2
        exit 1
    fi

    dir=$(dirname "$file")
    while IFS= read -r line || [[ -n "$line" ]]; do
        if [[ "$line" =~ $include_re ]]; then
            expand "$dir/${BASH_REMATCH[1]}"
        else
            printf '%s\n' "$line"
        fi
    done < "$file"
}

tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT

expand "$entry" > "$tmp"

# Refuse to produce a script that does not parse.
bash -n "$tmp"

mkdir -p "$(dirname "$output")"
install -m 755 "$tmp" "$output"
