#!/usr/bin/env bash
set -euo pipefail
# shellcheck disable=SC1091 # tests/lib.sh is linted as a file of its own.
source "${ROOT}/tests/lib.sh"

# A tag reference runs the actions of that tag, not those of the commit that the
# caller pins.
tagged="$(grep -rhoE 'mcanouil/typst-workflows/[^ "]+' "${ROOT}/.github/workflows" "${ROOT}/actions" || true)"
assert_eq "" "${tagged}" "internal references that name the repository"

refs="$(grep -rhoE '\./\.typst-workflows/actions/[^ "]+' "${ROOT}/.github/workflows" | sort -u || true)"
[[ -n "${refs}" ]] || {
  echo "  no internal reference found" >&2
  exit 1
}

# A reference to an action that does not exist passes actionlint and fails only
# when a job sets up, so each one must name a directory with an action.yml.
missing=""
while IFS= read -r ref; do
  action="${ref#./.typst-workflows/}"
  [[ -f "${ROOT}/${action}/action.yml" ]] || missing+="${action} "
done <<<"${refs}"
assert_eq "" "${missing}" "internal action references with no action.yml"

# A job that does not check out the workflow source first fails only when it
# reaches the action.
unsourced="$(awk '
  FNR == 1 || /^  [A-Za-z0-9_-]+:$/ { sourced = 0 }
  /^ +path: \.typst-workflows$/ { sourced = 1 }
  /uses: \.\/\.typst-workflows\// && !sourced { print FILENAME ":" FNR }
' "${ROOT}"/.github/workflows/*.yml)"
assert_eq "" "${unsourced}" "internal actions used before the checkout of the workflow source"
