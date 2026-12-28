# Choose a clipboard tool for this system. Tools are named after the command
# that copies: pbcopy, wl-copy, xclip or xsel.
#
# This file is also loaded by install.sh, so it must stay compatible with
# POSIX sh and "set -u".

# Print the tools that suit the current session, in order of preference
list_clipboard_tools() {
    if [ "$(uname -s)" = "Darwin" ]; then
        echo "pbcopy"
    elif [ -n "${WAYLAND_DISPLAY:-}" ] && [ -n "${DISPLAY:-}" ]; then
        # The X11 tools work here too, through XWayland
        echo "wl-copy xclip xsel"
    elif [ -n "${WAYLAND_DISPLAY:-}" ]; then
        echo "wl-copy"
    elif [ -n "${DISPLAY:-}" ]; then
        echo "xclip xsel"
    else
        # No graphical session, e.g. over SSH, so anything could be right
        echo "wl-copy xclip xsel"
    fi
}

# Print the tool to use. Fails if no suitable one is installed.
detect_clipboard_tool() {
    for clipboard_candidate in $(list_clipboard_tools); do
        if command -v "$clipboard_candidate" >/dev/null 2>&1; then
            echo "$clipboard_candidate"
            return 0
        fi
    done
    return 1
}

# Print the tool to recommend when none is installed
default_clipboard_tool() {
    list_clipboard_tools | cut -d ' ' -f 1
}
