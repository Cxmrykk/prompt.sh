# Write the Python helper to the temporary directory.
# The include below is expanded at build time.
create_python_helper() {
    PYTHON_HELPER="$TMP_DIR/tree.py"

    cat <<'PYTHON_PROGRAM' > "$PYTHON_HELPER"
# @include tree.py
PYTHON_PROGRAM
}
