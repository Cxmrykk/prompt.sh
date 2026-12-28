# Run cleanup_command in the current shell, so that directory changes and
# variables carry over to later commands. Being a separate function contains
# any "return", "break" or "set --" in the command.
execute_cleanup_command() {
    eval "$cleanup_command"
}

# Go through the given commands, asking what to do with each one
run_cleanup_commands() {
    local cleanup_command cleanup_action cleanup_status
    local cleanup_total=$#
    local cleanup_index=0
    local cleanup_failures=0
    local cleanup_run_all=false

    for cleanup_command in "$@"; do
        cleanup_index=$((cleanup_index + 1))
        print_cleanup_command

        if [ "$cleanup_run_all" = true ]; then
            cleanup_action="run"
        else
            read_cleanup_action
            # Show an edited command again before anything is run
            while [ "$cleanup_action" = "edit" ]; do
                edit_cleanup_command
                print_cleanup_command
                read_cleanup_action
            done
        fi

        case "$cleanup_action" in
            quit) break ;;
            skip) continue ;;
            all) cleanup_run_all=true ;;
        esac

        cleanup_status=0
        execute_cleanup_command || cleanup_status=$?

        if [ "$cleanup_status" -ne 0 ]; then
            cleanup_failures=$((cleanup_failures + 1))
            echo -e "\033[1;31mCommand failed with exit status $cleanup_status.\033[0m"

            # Later commands may depend on this one
            if [ "$cleanup_run_all" = true ] && [ "$cleanup_index" -lt "$cleanup_total" ]; then
                cleanup_run_all=false
                echo "Asking again before each remaining command."
            fi
        fi
    done

    echo ""
    if [ "$cleanup_action" = "quit" ]; then
        echo "Cleanup stopped. The remaining commands were not run."
    elif [ "$cleanup_failures" -gt 0 ]; then
        echo -e "\033[1;33mCleanup finished with $cleanup_failures failed command(s).\033[0m"
    else
        echo -e "\033[1;32mCleanup finished.\033[0m"
    fi

    : > "$cleanup_dir/cleanup_finished"
}

# Offer to run the cleanup commands, if there are any
run_cleanup() {
    # A copy, because a cleanup command could set its own TMP_DIR
    local cleanup_dir="$TMP_DIR"
    local choice

    if [ ${#cleanup_commands[@]} -eq 0 ]; then
        return 0
    fi

    print_cleanup_overview
    read -r -p "Go through the cleanup commands? (y/n): " choice || {
        choice=""
        echo ""
    }
    if [[ ! "$choice" =~ ^[Yy]$ ]]; then
        echo "Cleanup skipped."
        return 0
    fi

    # The subshell keeps the effects of the commands, including "exit", away
    # from this script. They run with default shell options, plus extglob to
    # match how they were split.
    (
        set +e +o pipefail
        shopt -s extglob
        run_cleanup_commands "${cleanup_commands[@]}"
    ) || true

    if [ ! -f "$cleanup_dir/cleanup_finished" ]; then
        echo ""
        echo -e "\033[1;33mCleanup ended early, because a command exited the shell.\033[0m"
    fi
}
