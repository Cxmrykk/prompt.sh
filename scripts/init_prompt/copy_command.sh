# Command that the generated scripts use to copy their output. Empty until it
# is loaded.
copy_command=""

# Print the command for this system
find_copy_command() {
    local tool

    tool=$(detect_clipboard_tool) || {
        tool=$(default_clipboard_tool)
        echo "Warning: No clipboard tool was found. The generated scripts will use $tool, so install that before running them." >&2
    }

    case "$tool" in
        xclip) echo "xclip -selection clipboard" ;;
        xsel) echo "xsel --clipboard --input" ;;
        *) echo "$tool" ;;
    esac
}

# Set copy_command. It is only looked up once, so that a warning is not
# repeated for every script.
load_copy_command() {
    if [ -z "$copy_command" ]; then
        copy_command=$(find_copy_command)
    fi
}
