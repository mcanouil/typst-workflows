#!/usr/bin/env bash
# Writes a commit of typst/package-check as the default of the rev input.
#
#   bump-package-check.sh <action.yml> <commit>
#
# Standard output takes the lines of GITHUB_OUTPUT: changed, and old and new
# when the file changed.
set -euo pipefail

usage='usage: bump-package-check.sh <action.yml> <commit>'
action="${1:?${usage}}"
new="${2-}"

if [[ ! "${new}" =~ ^[0-9a-f]{40}$ ]]; then
  printf 'the upstream commit is [%s], not a full commit SHA. Read it again with git ls-remote.\n' "${new}" >&2
  exit 1
fi

pin='^    default: "([0-9a-f]{40})"$'
old="$(sed -nE "s/${pin}/\1/p" "${action}")"

if [[ ! "${old}" =~ ^[0-9a-f]{40}$ ]]; then
  printf '%s must hold exactly one default with a full commit SHA. Set the default of the rev input.\n' "${action}" >&2
  exit 1
fi

if [[ "${old}" == "${new}" ]]; then
  echo "changed=false"
  exit 0
fi

rewritten="$(sed -E "s/${pin}/    default: \"${new}\"/" "${action}")"
printf '%s\n' "${rewritten}" >"${action}"
printf 'changed=true\nold=%s\nnew=%s\n' "${old}" "${new}"
