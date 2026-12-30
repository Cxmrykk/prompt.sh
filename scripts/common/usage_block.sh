# Print the help of this command as a Markdown code block, for use in a prompt.
# Requires print_usage.
print_usage_block() {
    echo "\`${0##*/}\`:"
    echo ""
    echo "\`\`\`text"
    print_usage
    echo "\`\`\`"
    echo ""
}
