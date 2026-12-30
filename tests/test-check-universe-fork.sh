#!/usr/bin/env bash
set -euo pipefail
# shellcheck disable=SC1091 # tests/lib.sh is linted as a file of its own.
source "${ROOT}/tests/lib.sh"

script="${ROOT}/actions/check-universe-fork/check-universe-fork.sh"

run_script() {
  status=0
  FORK="$1" "${script}" 2>"${SCRATCH}/err" || status=$?
}

for fork in typst-universe-packages packages my_fork.2; do
  run_script "${fork}"
  assert_status 0 "${status}" "fork ${fork}"
done

for fork in "" ' ' owner/packages 'a,b' $'a\nb' $'a\n' $'a\n::add-mask::x' 'a b'; do
  run_script "${fork}"
  assert_status 1 "${status}" "fork [${fork}]"
  assert_contains "$(<"${SCRATCH}/err")" "universe-fork is $(printf %q "${fork}")" "fork [${fork}]"
  assert_eq "1" "$(wc -l <"${SCRATCH}/err" | tr -d ' ')" "fork [${fork}]: lines of the message"
done
