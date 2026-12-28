#!/bin/sh
#
# Install prompt.sh on Linux or macOS:
#
#   curl -fsSL https://raw.githubusercontent.com/Cxmrykk/prompt.sh/HEAD/install.sh | sh
#
# Optional environment variables:
#
#   PREFIX                    Base directory. Default: ~/.local
#   BINDIR                    Directory for the scripts. Default: $PREFIX/bin
#   PROMPT_SH_REF             Branch, tag or commit. Default: the default branch
#   PROMPT_SH_NO_MODIFY_PATH  Set to 1 to leave your shell profile alone
#
# Everything is in functions, and main is called on the last line, so that a
# partial download does nothing. This file must stay compatible with POSIX sh.

set -eu

repo="Cxmrykk/prompt.sh"
ref="${PROMPT_SH_REF:-HEAD}"
bin_dir="${BINDIR:-${PREFIX:-$HOME/.local}/bin}"
os=$(uname -s)
work_dir=""
missing=""
clipboard=""
installed=""

info() {
    printf '%s\n' "$*"
}

warn() {
    printf 'Warning: %s\n' "$*" >&2
}

die() {
    printf 'Error: %s\n' "$*" >&2
    exit 1
}

has() {
    command -v "$1" >/dev/null 2>&1
}

# Ask a yes/no question. The script itself may be on stdin, so this uses the
# terminal. Without one, the answer is no.
ask() {
    if ! (: < /dev/tty) 2>/dev/null; then
        return 1
    fi
    printf '%s [y/N] ' "$1" > /dev/tty
    read -r answer < /dev/tty || return 1
    case "$answer" in
        [Yy]|[Yy][Ee][Ss]) return 0 ;;
        *) return 1 ;;
    esac
}

check_platform() {
    case "$os" in
        Linux|Darwin) ;;
        *) die "$os is not supported. Use Linux or macOS." ;;
    esac
}

create_work_dir() {
    work_dir=$(mktemp -d)
    trap 'rm -rf "$work_dir"' EXIT
    trap 'exit 1' HUP INT TERM
}

fetch_source() {
    url="https://github.com/$repo/archive/$ref.tar.gz"
    archive="$work_dir/source.tar.gz"

    info "Downloading $url"
    if has curl; then
        curl -fsSL "$url" -o "$archive" || die "The download failed."
    elif has wget; then
        wget -q -O "$archive" "$url" || die "The download failed."
    else
        die "curl or wget is required."
    fi

    mkdir "$work_dir/source"
    tar -xzf "$archive" -C "$work_dir/source" --strip-components=1 ||
        die "The download could not be unpacked."
}

is_available() {
    has "$1" || return 1

    # Without the Command Line Tools, macOS only has placeholders for these
    if [ "$os" = "Darwin" ] && [ "$(command -v "$1")" = "/usr/bin/$1" ]; then
        xcode-select -p >/dev/null 2>&1 || return 1
    fi
}

# Set missing to the packages that are needed, and clipboard to the tool in use
find_missing_packages() {
    missing=""
    for tool in bash git python3; do
        is_available "$tool" || missing="$missing $tool"
    done

    if ! clipboard=$(detect_clipboard_tool); then
        clipboard=""
        case "$(default_clipboard_tool)" in
            wl-copy) missing="$missing wl-clipboard" ;;
            xclip) missing="$missing xclip" ;;
        esac
    fi
}

# Print the command that installs the missing packages. Fails if unknown.
package_command() {
    if [ "$(id -u)" -eq 0 ]; then
        as_root=""
    elif has sudo; then
        as_root="sudo "
    elif has doas; then
        as_root="doas "
    else
        return 1
    fi

    if has apt-get; then
        info "${as_root}apt-get update && ${as_root}apt-get install -y$missing"
    elif has dnf; then
        info "${as_root}dnf install -y$missing"
    elif has pacman; then
        packages=$(info "$missing" | sed 's/python3/python/')
        info "${as_root}pacman -S --needed --noconfirm$packages"
    elif has zypper; then
        info "${as_root}zypper --non-interactive install$missing"
    elif has apk; then
        info "${as_root}apk add$missing"
    elif has xbps-install; then
        info "${as_root}xbps-install -Sy$missing"
    else
        return 1
    fi
}

install_missing_packages() {
    find_missing_packages
    if [ -z "$missing" ]; then
        return 0
    fi

    warn "Missing:$missing"

    if [ "$os" = "Darwin" ]; then
        info "Install Apple's Command Line Tools to get them:"
        info "  xcode-select --install"
    elif install_command=$(package_command); then
        info "This command installs them:"
        info "  $install_command"
        if ask "Run it now?"; then
            sh -c "$install_command" < /dev/tty ||
                warn "The packages could not be installed."
            find_missing_packages
        fi
    else
        info "Install them with your package manager."
    fi

    # The other tools can be added later, but the scripts cannot be built
    # without this one
    has bash || die "Bash is required. Install it and try again."
}

install_scripts() {
    build_dir="$work_dir/build"

    # Compile everything first, so that a failure leaves nothing half installed
    for entry in "$work_dir"/source/scripts/*/main.sh; do
        name=$(basename "$(dirname "$entry")")
        bash "$work_dir/source/tools/bundle.sh" "$entry" "$build_dir/$name"
        installed="$installed $name"
    done

    mkdir -p "$bin_dir"
    bin_dir=$(cd "$bin_dir" && pwd)
    install -m 755 "$build_dir"/* "$bin_dir"
    info "Installed to $bin_dir:$installed"
}

# Set profile and path_line for the user's login shell
choose_profile() {
    path_line="export PATH=\"$bin_dir:\$PATH\""

    case "$(basename "${SHELL:-sh}")" in
        zsh)
            profile="${ZDOTDIR:-$HOME}/.zshrc"
            ;;
        bash)
            if [ "$os" != "Darwin" ]; then
                profile="$HOME/.bashrc"
            elif [ -f "$HOME/.bash_profile" ]; then
                profile="$HOME/.bash_profile"
            else
                # Creating .bash_profile would stop Bash from reading this one
                profile="$HOME/.profile"
            fi
            ;;
        fish)
            profile="${XDG_CONFIG_HOME:-$HOME/.config}/fish/conf.d/prompt_sh.fish"
            path_line="set -gx PATH \"$bin_dir\" \$PATH"
            ;;
        *)
            profile="$HOME/.profile"
            ;;
    esac
}

append_to_profile() {
    mkdir -p "$(dirname "$profile")" || return 1
    printf '\n# Added by the prompt.sh installer\n%s\n' "$path_line" >> "$profile"
}

configure_path() {
    case ":$PATH:" in
        *":$bin_dir:"*) return 0 ;;
    esac

    choose_profile
    info ""

    if [ -f "$profile" ] && grep -qxF "$path_line" "$profile"; then
        info "$bin_dir is already in $profile. Open a new terminal to use it."
    elif [ "${PROMPT_SH_NO_MODIFY_PATH:-0}" != "1" ] &&
        append_to_profile 2>/dev/null; then
        info "Added $bin_dir to your PATH in $profile."
        info "Open a new terminal before you continue."
    else
        info "$bin_dir is not on your PATH. Add this line to $profile:"
        info "  $path_line"
    fi
}

print_summary() {
    info ""
    if [ -n "$clipboard" ]; then
        info "Clipboard tool: $clipboard"
    fi
    if [ -n "$missing" ]; then
        warn "Still missing:$missing. Some commands will not work without them."
    fi
    info "Done. Run 'init_prompt' in the main folder of a project to get started."
}

main() {
    check_platform
    create_work_dir
    fetch_source

    # Shared with the scripts, so both choose the same clipboard tool
    . "$work_dir/source/scripts/common/clipboard.sh"

    install_missing_packages
    install_scripts
    configure_path
    print_summary
}

main "$@"
