#!/bin/bash

# Start in the prompt directory, so this can be run from anywhere.
cd "$(dirname "${BASH_SOURCE[0]}")" || exit 1

(
  set -e

  cd ..
  printf "# Source Code\n\n"
  # log_files README.md Makefile
  # log_directory src .js .css

  cd prompt
  cat task.md

) | wl-copy
