# Print the command that prompt.sh should use to copy its output
find_copy_command() {
    local tool

    tool=$(detect_clipboard_tool) || {
        tool=$(default_clipboard_tool)
        echo "Warning: No clipboard tool was found. prompt.sh will use $tool, so install that before running it." >&2
    }

    case "$tool" in
        xclip) echo "xclip -selection clipboard" ;;
        xsel) echo "xsel --clipboard --input" ;;
        *) echo "$tool" ;;
    esac
}
