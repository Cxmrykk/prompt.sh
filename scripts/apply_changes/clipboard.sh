# Print the clipboard contents using whichever utility is available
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
