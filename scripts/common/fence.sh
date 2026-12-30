# Print the awk program that chooses a code fence.
# The include below is expanded at build time.
fence_program() {
    cat <<'AWK_PROGRAM'
# @include fence.awk
AWK_PROGRAM
}

# Print the fence to put around the text on stdin, so that code blocks inside
# it don't end the outer one. The C locale makes awk accept any bytes.
choose_fence() {
    LC_ALL=C awk "$(fence_program)"
}
