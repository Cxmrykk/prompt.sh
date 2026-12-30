#!/usr/bin/env bash

# Start in the prompt directory, so this can be run from anywhere.
cd "$(dirname "${BASH_SOURCE[0]}")" || exit 1

(
  set -e

  printf '# Tools\n\n'
  log_files --usage
  log_directory --usage
  log_tree --usage

  cd ..
  printf '# Project Files\n\n'
  log_tree -g -s .

  cd prompt
  cat agent.md

) | ${COPY:-@clipboard}
