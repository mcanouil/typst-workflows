#!/usr/bin/env bash
set -euo pipefail
# shellcheck disable=SC1091 # tests/lib.sh is linted as a file of its own.
source "${ROOT}/tests/lib.sh"

# An App token without a permission input holds every permission of the
# installation, and one with an owner but no repositories reaches every
# repository of that owner. Both pass actionlint, and zizmor sees neither,
# because it does not know the token action of release-actions.
faults() {
  yq -N '
    .jobs[].steps[]
    | select(.uses // "" | test("^(mcanouil/release-actions/token|actions/create-github-app-token)@"))
    | .with = (.with // {})
    | select(
        ([.with | to_entries | .[] | select((.key | test("^permission-")) and (.value // "") != "")] | length == 0)
        or ((.with.owner // "") != "" and (.with.repositories // "") == "")
      )
    | filename + ": " + .name
  ' "$@"
}

cat >"${SCRATCH}/workflow.yml" <<'EOS'
jobs:
  one:
    steps:
      - name: No input
        uses: mcanouil/release-actions/token@v1
      - name: No permission
        uses: mcanouil/release-actions/token@v1
        with:
          app-id: id
      - name: Empty permission
        uses: actions/create-github-app-token@v3
        with:
          permission-contents: ""
      - name: Every repository
        uses: mcanouil/release-actions/token@v1
        with:
          owner: o
          permission-contents: write
      - name: Good
        uses: mcanouil/release-actions/token@v1
        with:
          owner: o
          repositories: r
          permission-contents: write
      - name: Another action
        uses: mcanouil/release-actions/land@v1
  reusable:
    uses: ./.github/workflows/checks.yml
EOS
expected=""
for step in "No input" "No permission" "Empty permission" "Every repository"; do
  expected+="${SCRATCH}/workflow.yml: ${step}"$'\n'
done
assert_eq "${expected%$'\n'}" "$(faults "${SCRATCH}/workflow.yml")" "faults of the sample workflow"

assert_eq "" "$(faults "${ROOT}"/.github/workflows/*.yml)" "App tokens with more access than the job needs"
