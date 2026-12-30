#!/usr/bin/env bash
set -euo pipefail
# shellcheck disable=SC1091 # tests/lib.sh is linted as a file of its own.
source "${ROOT}/tests/lib.sh"

script="${ROOT}/actions/check-name-version/check-name-version.sh"

run_script() {
  status=0
  NAME="$1" VERSION="$2" "${script}" 2>"${SCRATCH}/err" || status=$?
}

assert_refused() {
  run_script "$1" "$2"
  assert_status 1 "${status}" "name [$1], version [$2]"
  assert_contains "$(cat "${SCRATCH}/err")" "$3" "name [$1], version [$2]"
  assert_eq "1" "$(wc -l <"${SCRATCH}/err" | tr -d ' ')" "name [$1], version [$2]: lines of the message"
}

for name in gribouille a 3d-plots; do
  run_script "${name}" 0.10.2
  assert_status 0 "${status}" "name ${name}"
done

assert_refused "" 0.1.0 "name is ''"
for name in Gribouille -plots my_plots 'my plots' ../plots plots/x 'plots;id' 'plots.tar'; do
  assert_refused "${name}" 0.1.0 "name is "
done
assert_refused Gribouille 0.1.0 "name is Gribouille"
assert_refused $'plots\nstate=none' 0.1.0 "name is $'plots\\nstate=none'"

assert_refused plots "" "version is ''"
for version in 1 1.2 1.2.3.4 v1.2.3 01.2.3 1.2.x ../1.2.3 '1.2.3 ' '1.2.3;id'; do
  assert_refused plots "${version}" "version is "
done
assert_refused plots 1.2 "version is 1.2"
assert_refused plots $'1.2.3\n::add-mask::x' "version is $'1.2.3\\n::add-mask::x'"
assert_refused plots $'1.2.3\n' "version is $'1.2.3\\n'"
