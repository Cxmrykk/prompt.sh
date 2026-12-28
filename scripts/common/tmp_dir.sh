# Create a temporary directory that is removed on exit
create_tmp_dir() {
    TMP_DIR=$(mktemp -d) || exit 1
    trap 'rm -rf "$TMP_DIR"' EXIT
}
