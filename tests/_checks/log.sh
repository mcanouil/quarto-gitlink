#!/usr/bin/env bash
# log.sh <document> <text>...: render a copy of the document, and look for each
# text in the log. A message of several lines has its level on the first line
# only, so 'printsMessage' cannot read the other lines.
# Set QUARTO to test another binary.
set -euo pipefail

tests="$(cd "$(dirname "$0")/.." && pwd)"
document="$1"
shift
tmp="$(mktemp -d)"
trap 'rm -rf "${tmp}"' EXIT

cp -R "${tests}/../_extensions" "${tmp}/_extensions"
cp -R "${tests}/$(dirname "${document}")/." "${tmp}/"
page="$(basename "${document}" .qmd)"
log="$(cd "${tmp}" && "${QUARTO:-quarto}" render "${page}.qmd" --to html 2>&1 </dev/null)" || {
	printf '%s\n' "${log}" >&2
	exit 1
}
status=0
for text in "$@"; do
	grep -qF -- "${text}" <<<"${log}" || {
		echo "not ok - the log lacks: ${text}"
		status=1
	}
done
if [[ "${document}" == custom/rejected-patterns.qmd ]]; then
	count="$(grep -cF -- 'User pattern must have exactly one capture group' <<<"${log}" || true)"
	[[ "${count}" -eq 4 ]] || {
		echo "not ok - ${count} user patterns were rejected for their captures, not 4"
		status=1
	}
fi
exit "${status}"
