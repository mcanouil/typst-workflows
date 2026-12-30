#!/usr/bin/env bash
# Refuses a package NAME or VERSION, read from the environment, that is not
# well formed. A job that runs code of the caller gives both values.
set -euo pipefail
export LC_ALL=C

die() {
  if [[ "${GITHUB_ACTIONS:-}" == "true" ]]; then
    printf '::error::%s\n' "$*" >&2
  else
    printf 'check-name-version: %s\n' "$*" >&2
  fi
  exit 1
}

name_re='^[a-z0-9][a-z0-9-]*$'
version_re='^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$'

# %q keeps the message on one line, so a value cannot add a workflow command.
[[ "${NAME-}" =~ ${name_re} ]] ||
  die "the package name is $(printf %q "${NAME-}"). Use lowercase letters, digits and hyphens for name in typst.toml, and start with a letter or a digit."
[[ "${VERSION-}" =~ ${version_re} ]] ||
  die "the package version is $(printf %q "${VERSION-}"). Use x.y.z for version in typst.toml, such as 0.1.0."
