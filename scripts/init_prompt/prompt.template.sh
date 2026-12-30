#!/usr/bin/env bash

# Start in the prompt directory, so this can be run from anywhere.
cd "$(dirname "${BASH_SOURCE[0]}")" || exit 1

(
  set -e

  cd ..
  printf "# Source Code\n\n"
  # @commands

  cd prompt
  cat prompt.md

) | ${COPY:-@clipboard}
