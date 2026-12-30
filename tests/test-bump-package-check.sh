#!/usr/bin/env bash
set -euo pipefail
# shellcheck disable=SC1091 # tests/lib.sh is linted as a file of its own.
source "${ROOT}/tests/lib.sh"

script="${ROOT}/.github/scripts/bump-package-check.sh"
action="${SCRATCH}/action.yml"
old="1111111111111111111111111111111111111111"
new="2222222222222222222222222222222222222222"

reset() {
  cp "${ROOT}/actions/setup-package-check/action.yml" "${action}"
}

# The real action has the one line that the script rewrites.
reset
current="$(sed -nE 's/^    default: "([0-9a-f]{40})"$/\1/p' "${action}")"
out="$("${script}" "${action}" "${new}")"
assert_eq "changed=true"$'\n'"old=${current}"$'\n'"new=${new}" "${out}" "outputs of a new commit"
assert_eq "    default: \"${new}\"" "$(grep -F "${new}" "${action}")" "rewritten line"
changes="$(diff "${ROOT}/actions/setup-package-check/action.yml" "${action}" | grep -c '^>' || true)"
assert_eq "1" "${changes}" "lines changed"

# The pinned commit changes nothing.
reset
out="$("${script}" "${action}" "${current}")"
assert_eq "changed=false" "${out}" "outputs of the pinned commit"
cmp -s "${ROOT}/actions/setup-package-check/action.yml" "${action}" || {
  echo "  the file changed for the pinned commit" >&2
  exit 1
}

# An answer that is not one commit leaves the file alone.
for bad in "" "main" "${new:0:12}" "${new}"$'\n'"${old}"; do
  reset
  status=0
  "${script}" "${action}" "${bad}" >/dev/null 2>&1 || status=$?
  assert_status "${status}" 1 "status of the commit [${bad}]"
  cmp -s "${ROOT}/actions/setup-package-check/action.yml" "${action}" || {
    echo "  the file changed for [${bad}]" >&2
    exit 1
  }
done

# The script cannot tell which line to rewrite without exactly one pin.
for count in 0 2; do
  : >"${action}"
  for ((i = 0; i < count; i++)); do
    printf '    default: "%s"\n' "${old}" >>"${action}"
  done
  status=0
  "${script}" "${action}" "${new}" >/dev/null 2>&1 || status=$?
  assert_status "${status}" 1 "status with ${count} pins"
done
