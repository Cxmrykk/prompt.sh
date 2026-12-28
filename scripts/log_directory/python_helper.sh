# Write the Python helper to a temporary file that is removed on exit.
# The include below is expanded at build time.
create_python_helper() {
    PYTHON_HELPER=$(mktemp 2>/dev/null || mktemp -t 'log_dir_helper')
    trap 'rm -f "$PYTHON_HELPER"' EXIT

    cat <<'PYTHON_PROGRAM' > "$PYTHON_HELPER"
# @include tree.py
PYTHON_PROGRAM
}
