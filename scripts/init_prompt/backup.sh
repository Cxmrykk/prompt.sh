# Print an unused path for a backup of a file in prompt/, such as
# prompt/prompt.261230-1415.sh
get_backup_path() {
    local stem="${1%.*}"
    local extension=".${1##*.}"
    local count=2
    local timestamp path

    # The name of a hidden file is not an extension
    if [[ "$1" == .* ]]; then
        stem="$1"
        extension=""
    fi

    timestamp=$(date +%y%m%d-%H%M)
    path="prompt/$stem.$timestamp$extension"
    while [ -e "$path" ]; do
        path="prompt/$stem.$timestamp-$count$extension"
        count=$((count + 1))
    done
    printf '%s\n' "$path"
}

# Back up a file in prompt/, given by name
back_up_file() {
    local backup

    backup=$(get_backup_path "$1")
    cp -p "prompt/$1" "$backup"
    echo "Backed up: prompt/$1 to $backup"
}

