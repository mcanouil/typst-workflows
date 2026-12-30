#!/usr/bin/env bash
# Applies a patch that another job made to the files of the checkout, after a
# check of each path. Reads PATCH (the patch file) from the environment, and
# the allowed paths as FILES_LIST (a file with one path per line) or DIRECTORY.
# Nothing is staged at the end.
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
files_list="${FILES_LIST:-}"
directory="${DIRECTORY:-}"

[[ -s "${patch}" ]] || die "the patch ${patch} is missing or empty."
[[ -n "${files_list}" && -z "${directory}" ]] || [[ -z "${files_list}" && -n "${directory}" ]] ||
  die "give files-list or directory, and not both."
if [[ -n "${directory}" ]]; then
  prefix="${directory#./}"
  prefix="${prefix%/}/"
  case "/${prefix}" in
  //* | */./* | */../*) die "directory is '${directory}'. Give a directory inside the repository." ;;
  esac
else
  [[ -f "${files_list}" ]] || die "the list of files ${files_list} does not exist."
fi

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
  if [[ -n "${directory}" ]]; then
    [[ "${path}" == "${prefix}"* ]] ||
      die "the patch changes ${path}, which is not under ${prefix}."
  else
    grep -qxF -- "${path}" "${files_list}" ||
      die "the patch changes ${path}, which is not in the list of changed files."
  fi
done <"${entries}"

# --index refuses a file that is not as the commit has it. The reset keeps a
# deleted file in the index, because land refuses a path that is neither on
# disk nor in the index.
git apply --index "${patch}" || die "the patch ${patch} does not apply to $(git rev-parse HEAD)."
git reset --quiet
