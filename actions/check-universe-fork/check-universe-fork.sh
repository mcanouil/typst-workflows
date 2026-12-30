#!/usr/bin/env bash
# Refuses a FORK, read from the environment, that is not one repository name.
set -euo pipefail
export LC_ALL=C

die() {
  if [[ "${GITHUB_ACTIONS:-}" == "true" ]]; then
    printf '::error::%s\n' "$*" >&2
  else
    printf 'check-universe-fork: %s\n' "$*" >&2
  fi
  exit 1
}

fork_re='^[A-Za-z0-9._-]+$'

# %q keeps the message on one line, so a value cannot add a workflow command.
[[ "${FORK-}" =~ ${fork_re} ]] ||
  die "universe-fork is $(printf %q "${FORK-}"). Use the name of one repository, without its owner, such as typst-universe-packages."
