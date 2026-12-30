#!/usr/bin/env bash
# Applies a patch that another job made to the files of the checkout, after a
# check of each path. Reads PATCH (the patch file) and FILES_LIST (a file with
# the allowed paths, one per line) from the environment. Nothing is staged at
# the end.
set -euo pipefail

die() {
  if [[ "${GITHUB_ACTIONS:-}" == "true" ]]; then
    printf '::error::%s\n' "$*" >&2
  else
    printf 'apply-patch: %s\n' "$*" >&2
  fi
  exit 1
}

patch="${PATCH:?PATCH is not set.}"
files_list="${FILES_LIST:?FILES_LIST is not set.}"

[[ -s "${patch}" ]] || die "the patch ${patch} is missing or empty."
[[ -f "${files_list}" ]] || die "the list of files ${files_list} does not exist."

entries="$(mktemp)"
trap 'rm -f "${entries}"' EXIT
# A rename shows only its new path. The reverse patch shows the old one.
{ git apply --numstat -z "${patch}" && git apply --numstat -z --reverse "${patch}"; } >"${entries}" ||
  die "git cannot read the patch ${patch}."

while IFS= read -r -d '' entry; do
  path="${entry#*$'\t'*$'\t'}"
  case "/${path}/" in
  //* | */../* | */./* | */.git/* | /.github/workflows/* | /.typst-workflows/*)
    die "the patch changes ${path}, which this job must not write."
    ;;
  esac
  grep -qxF -- "${path}" "${files_list}" ||
    die "the patch changes ${path}, which is not in the list of changed files."
done <"${entries}"

# --index refuses a file that is not as the commit has it. The reset keeps a
# deleted file in the index, because land refuses a path that is neither on
# disk nor in the index.
git apply --index "${patch}" || die "the patch ${patch} does not apply to $(git rev-parse HEAD)."
git reset --quiet
