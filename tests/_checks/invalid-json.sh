#!/usr/bin/env bash
# Quarto 1 logs an error of its own for a project metadata file that is not
# JSON, so no policy of a test document accepts this render.
# Set QUARTO to test another binary.
set -euo pipefail

tests="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "${tmp}"' EXIT

cp -R "${tests}/../_extensions" "${tmp}/_extensions"
cp "${tests}/_filters/break-execute-info.lua" "${tmp}/"
printf -- '---\nfilters: [break-execute-info.lua, gitlink]\nbreak-execute-info: invalid-json\nextensions:\n  gitlink:\n    repository-name: owner/repo\n---\n\nIssue #1.\n' >"${tmp}/page.qmd"

log="$(cd "${tmp}" && "${QUARTO:-quarto}" render page.qmd --to html 2>&1 </dev/null)" || {
	printf '%s\n' "${log}" >&2
	exit 1
}
grep -qF -- "Could not read the project metadata (invalid JSON) from" <<<"${log}" || {
	echo "not ok - no warning about the invalid JSON"
	exit 1
}
grep -qF -- 'href="https://github.com/owner/repo/issues/1"' "${tmp}/page.html" || {
	echo "not ok - the reference did not become a link"
	exit 1
}
