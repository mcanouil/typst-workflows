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

# These faults pass actionlint and show only in a run: an action used before the
# checkout of the workflow source, a source checkout that is not at the workflow
# commit, and a source folder that Git lists in the repository of the caller.
faults="$(awk '
  function end_step() {
    if (path) {
      if (!repository || !ref) print where ": source checkout is not at the workflow commit"
      sourced = 1
    }
    path = repository = ref = 0
  }
  function end_job() {
    end_step()
    if (sourced && caller && !hidden) print job ": workflow source is not hidden from Git"
    sourced = caller = hidden = 0
  }
  FNR == 1 { end_job() }
  /^  [A-Za-z0-9_-]+:$/ { end_job(); job = FILENAME ":" FNR }
  /^      - / { end_step(); where = FILENAME ":" FNR }
  /^      - name: Checkout repository$/ { caller = 1 }
  /^          path: \.typst-workflows$/ { path = 1 }
  /^          repository: \$\{\{ job\.workflow_repository \}\}$/ { repository = 1 }
  /^          ref: \$\{\{ job\.workflow_sha \}\}$/ { ref = 1 }
  /^        run: echo .\/\.typst-workflows\/. >>\.git\/info\/exclude$/ { hidden = 1 }
  /uses: \.\/\.typst-workflows\// && !sourced { print FILENAME ":" FNR ": action used before the source checkout" }
  END { end_job() }
' "${ROOT}"/.github/workflows/*.yml)"
assert_eq "" "${faults}" "jobs that use the workflow source"
