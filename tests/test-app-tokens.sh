#!/usr/bin/env bash
set -euo pipefail
# shellcheck disable=SC1091 # tests/lib.sh is linted as a file of its own.
source "${ROOT}/tests/lib.sh"

# zizmor does not know the token action of release-actions.
faults() {
  local file
  for file in "$@"; do
    yq -o json "${file}" | jq -r --arg file "${file##*/}" '
      def narrow:
        [to_entries[] | select(
          (.key | IN("permission-contents", "permission-pull-requests"))
          and (.value | IN("read", "write"))
        )] | length > 0;
      # GitHub refuses a token that asks for a permission the installed App
      # lacks, such as workflows.
      def granted:
        [keys[] | select(startswith("permission-"))
          | select(IN("permission-contents", "permission-pull-requests") | not)] | length == 0;
      .jobs[] | (.steps // []) as $steps | range($steps | length) as $i | $steps[$i]
      | select(.uses // "" | test("^(mcanouil/release-actions/token|actions/create-github-app-token)@"))
      | (.with // {}) as $with
      | ($with.repositories // "") as $repositories
      | any($steps[:$i][];
          (.uses // "" | startswith("./.typst-workflows/actions/check-universe-fork"))
          and .if == null and .["continue-on-error"] == null
          and .with.fork == $repositories) as $checked
      | select(
          ($with | narrow | not)
          or ($with | granted | not)
          or ($with | has("owner")) and ($repositories == "" or ($checked | not))
        )
      | "\($file): \(.name)"
    '
  done
}

cat >"${SCRATCH}/workflow.yml" <<'EOS'
jobs:
  faults:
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
      - name: Misspelt permission
        uses: mcanouil/release-actions/token@v1
        with:
          permission-content: write
      - name: Permission from an expression
        uses: mcanouil/release-actions/token@v1
        with:
          permission-contents: ${{ inputs.level }}
      - name: Permission that the App does not have
        uses: mcanouil/release-actions/token@v1
        with:
          permission-contents: write
          permission-workflows: write
      - name: Every repository
        uses: mcanouil/release-actions/token@v1
        with:
          owner: o
          permission-contents: write
      - name: Unchecked repository
        uses: mcanouil/release-actions/token@v1
        with:
          owner: o
          repositories: ${{ inputs.fork }}
          permission-contents: write
      - uses: ./.typst-workflows/actions/check-universe-fork
        with:
          fork: ${{ inputs.fork }}
      - name: Another repository than the checked one
        uses: mcanouil/release-actions/token@v1
        with:
          owner: o
          repositories: ${{ inputs.other }}
          permission-contents: write
  skipped-check:
    steps:
      - uses: ./.typst-workflows/actions/check-universe-fork
        if: ${{ inputs.check }}
        with:
          fork: ${{ inputs.fork }}
      - name: Check that can be skipped
        uses: mcanouil/release-actions/token@v1
        with:
          owner: o
          repositories: ${{ inputs.fork }}
          permission-contents: write
  good:
    steps:
      - name: This repository
        uses: mcanouil/release-actions/token@v1
        with:
          permission-contents: read
      - uses: ./.typst-workflows/actions/check-universe-fork
        with:
          fork: ${{ inputs.fork }}
      - name: Checked repository
        uses: mcanouil/release-actions/token@v1
        with:
          owner: o
          repositories: ${{ inputs.fork }}
          permission-contents: write
      - name: Another action
        uses: mcanouil/release-actions/land@v1
  reusable:
    uses: ./.github/workflows/checks.yml
EOS
expected=""
for step in "No input" "No permission" "Empty permission" "Misspelt permission" "Permission from an expression" \
  "Permission that the App does not have" "Every repository" "Unchecked repository" "Another repository than the checked one" "Check that can be skipped"; do
  expected+="workflow.yml: ${step}"$'\n'
done
assert_eq "${expected%$'\n'}" "$(faults "${SCRATCH}/workflow.yml")" "faults of the sample workflow"

assert_eq "" "$(faults "${ROOT}"/.github/workflows/*.yml)" "App tokens with more access than the job needs"
