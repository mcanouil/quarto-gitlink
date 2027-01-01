#!/usr/bin/env bash
# log.sh <document> <text>...: render a copy of the document, and look for each
# text in the log. A message of several lines has its level on the first line
# only, so 'printsMessage' cannot read the other lines.
# With LINE_TEXT and LINE_TOTAL set, the log holds that text on COUNT lines.
# Set QUARTO to test another binary.
set -euo pipefail

# shellcheck source=tests/_extensions/mcanouil/extension-test/checks/lib.sh
source "$(dirname "${BASH_SOURCE[0]}")/../_extensions/mcanouil/extension-test/checks/lib.sh"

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
for text in "$@"; do
	expect "log: ${text}" "this text in the render log" grep -qF -- "${text}" <<<"${log}"
done
if [[ -n "${LINE_TEXT:-}" ]]; then
	count="$(grep -cF -- "${LINE_TEXT}" <<<"${log}" || true)"
	expect "${LINE_TEXT}" "${LINE_TOTAL} lines, found ${count}" test "${count}" -eq "${LINE_TOTAL}"
fi
tap_done
