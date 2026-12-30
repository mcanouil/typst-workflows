#!/usr/bin/env bash
set -euo pipefail
# shellcheck disable=SC1091 # tests/lib.sh is linted as a file of its own.
source "${ROOT}/tests/lib.sh"

script="${ROOT}/actions/apply-patch/apply-patch.sh"
repo="${SCRATCH}/repo"
list="${SCRATCH}/files.txt"
patch="${SCRATCH}/change.patch"
directory=""

git init --quiet --initial-branch=main "${repo}"
cd "${repo}"
git config user.name Test
git config user.email test@example.com
git config commit.gpgsign false
mkdir -p .github/workflows tests/golden
printf 'version = "0.1.0"\n' >typst.toml
printf 'one\ntwo\nthree\nfour\n' >old.txt
printf '\000\001\002' >logo.png
printf 'name: CI\n' >.github/workflows/ci.yml
printf '\000\001' >tests/golden/plot.png
printf '\000\002' >tests/golden/orphan.png
git add -A
git commit --quiet --message base

# Writes the staged change to the patch, then puts the repository back.
make_patch() {
  git add -A
  git diff --cached --binary "$@" HEAD >"${patch}"
  git reset --quiet --hard
}

run_script() {
  status=0
  PATCH="${patch}" FILES_LIST="${list}" DIRECTORY="${directory}" "${script}" 2>"${SCRATCH}/err" || status=$?
}

assert_refused() {
  run_script
  assert_status 1 "${status}" "$1"
  assert_contains "$(cat "${SCRATCH}/err")" "$2" "$1"
  assert_eq "" "$(git status --porcelain)" "$1 leaves the tree as it was"
}

# A changed, a new, a deleted and a binary file.
printf 'version = "0.2.0"\n' >typst.toml
printf 'new\n' >'new file.txt'
rm old.txt
printf '\000\003\004\005' >logo.png
make_patch --no-renames
printf '%s\n' typst.toml 'new file.txt' old.txt logo.png >"${list}"
run_script
assert_status 0 "${status}" "apply"
assert_eq 'version = "0.2.0"' "$(cat typst.toml)" "changed file"
assert_eq "new" "$(cat 'new file.txt')" "new file"
assert_eq "000003004005" "$(od -An -to1 logo.png | tr -d ' \n')" "binary file"
[[ ! -e old.txt ]] || {
  echo "  deleted file: old.txt still exists" >&2
  exit 1
}

# land refuses a listed file that is not on disk and not in the index.
assert_eq "old.txt" "$(git ls-files -- old.txt)" "deleted file stays in the index"
assert_eq "" "$(git diff --cached --name-only)" "nothing is staged"
git add -A -- typst.toml 'new file.txt' old.txt logo.png
assert_eq "$(cat "${patch}")" "$(git diff --cached --binary --no-renames HEAD)" "landed change"
git reset --quiet --hard

# A path that the list does not have.
printf '%s\n' typst.toml 'new file.txt' logo.png >"${list}"
assert_refused "path outside the list" "old.txt"

# The list is matched as whole lines, not as a pattern.
printf '%s\n' typst.toml 'new file.txt' 'old.txt.bak' 'old?txt' logo.png >"${list}"
assert_refused "path that resembles a listed one" "old.txt"

# A rename names only the new path in --numstat, but it also deletes the old one.
git mv old.txt moved.txt
make_patch --find-renames
printf 'moved.txt\n' >"${list}"
assert_refused "rename of a path outside the list" "old.txt"

# Workflow files are refused although the list has them.
printf 'name: Changed\n' >.github/workflows/ci.yml
make_patch
printf '.github/workflows/ci.yml\n' >"${list}"
assert_refused "workflow file" ".github/workflows/ci.yml"

# Paths that git diff never writes, but that a changed patch can hold.
for path in ../escape /tmp/escape sub/../../escape .git/config .typst-workflows/actions/x.sh \
  ./.github/workflows/evil.yml .github//workflows/evil.yml; do
  printf 'diff --git a/%s b/%s\nnew file mode 100644\n--- /dev/null\n+++ b/%s\n@@ -0,0 +1 @@\n+evil\n' \
    "${path}" "${path}" "${path}" >"${patch}"
  printf '%s\n' "${path}" >"${list}"
  assert_refused "path ${path}" "the patch"
done

# A patch that does not match the commit changes nothing.
printf 'version = "0.2.0"\n' >typst.toml
make_patch
sed -i.bak 's/0\.1\.0/0.0.9/' "${patch}"
printf 'typst.toml\n' >"${list}"
assert_refused "patch of another commit" "does not apply"

# A missing list and an empty patch stop the step.
rm "${list}"
assert_refused "missing list" "files.txt"
: >"${patch}"
assert_refused "empty patch" "missing or empty"

# A directory in place of the list: a changed, a new and a deleted golden.
list=""
for directory in tests/golden tests/golden/ ./tests/golden; do
  printf '\000\003' >tests/golden/plot.png
  mkdir -p 'tests/golden/new dir'
  printf '\000\004' >'tests/golden/new dir/new.png'
  rm tests/golden/orphan.png
  make_patch --no-renames
  run_script
  assert_status 0 "${status}" "directory ${directory}"
  assert_eq "" "$(git diff --cached --name-only)" "directory ${directory}: nothing is staged"
  git add -A -- "${directory}"
  assert_eq "$(cat "${patch}")" "$(git diff --cached --binary --no-renames HEAD)" "directory ${directory}: landed change"
  git reset --quiet --hard
done

# Every golden is deleted, so the directory is gone, but land still finds it in the index.
directory=tests/golden
rm -r tests/golden
make_patch --no-renames
run_script
assert_status 0 "${status}" "deleted directory"
assert_eq "2" "$(git ls-files -- tests/golden | wc -l | tr -d ' ')" "deleted directory stays in the index"
git reset --quiet --hard

# Paths outside the directory.
printf 'version = "0.2.0"\n' >typst.toml
printf '\000\003' >tests/golden/plot.png
make_patch --no-renames
assert_refused "file outside the directory" "typst.toml"

mkdir tests/golden-other
printf 'new\n' >tests/golden-other/new.txt
make_patch --no-renames
assert_refused "directory with the same prefix" "tests/golden-other/new.txt"

printf 'new\n' >tests/golden.txt
make_patch --no-renames
directory='tests/golde?'
assert_refused "directory that is a pattern" "tests/golden.txt"
directory='tests/*'
assert_refused "directory that is a wildcard" "tests/golden.txt"

directory=tests/golden
git mv old.txt tests/golden/moved.txt
make_patch --find-renames
assert_refused "rename into the directory" "old.txt"

printf 'diff --git a/%s b/%s\nnew file mode 100644\n--- /dev/null\n+++ b/%s\n@@ -0,0 +1 @@\n+evil\n' \
  tests/golden/../../evil tests/golden/../../evil tests/golden/../../evil >"${patch}"
assert_refused "path that leaves the directory" "must not write"

# The directory does not lift the rule on workflow files.
directory=.github
printf 'name: Changed\n' >.github/workflows/ci.yml
make_patch --no-renames
assert_refused "workflow file in the directory" ".github/workflows/ci.yml"

# A directory must name a part of the repository.
printf '\000\003' >tests/golden/plot.png
make_patch --no-renames
for directory in . ./ / /tests/golden ../golden tests/../tests/golden; do
  assert_refused "directory '${directory}'" "inside the repository"
done

# The patch needs one rule, and only one.
directory=""
assert_refused "no rule" "files-list or directory"
directory=tests/golden
list="${SCRATCH}/files.txt"
printf 'tests/golden/plot.png\n' >"${list}"
assert_refused "two rules" "files-list or directory"
