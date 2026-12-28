# Print the clipboard contents using the tool that suits this system
get_clipboard() {
    local tool

    tool=$(detect_clipboard_tool) || {
        echo "Error: No clipboard tool found. Install wl-clipboard (Wayland), or xclip or xsel (X11)." >&2
        exit 1
    }

    case "$tool" in
        pbcopy) pbpaste ;;
        wl-copy) wl-paste ;;
        xclip) xclip -selection clipboard -o ;;
        xsel) xsel --clipboard --output ;;
    esac
}
