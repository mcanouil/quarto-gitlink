#!/usr/bin/env bash
# The built-in platforms file ships with the extension, so a copy without it is
# the only way to reach the failure to read it.
set -euo pipefail

# shellcheck source=tests/_extensions/mcanouil/extension-test/checks/lib.sh
source "$(dirname "${BASH_SOURCE[0]}")/../_extensions/mcanouil/extension-test/checks/lib.sh"

root="$(cd "$(dirname "$0")/../.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "${tmp}"' EXIT

cp -R "${root}/_extensions" "${tmp}/_extensions"
rm "${tmp}/_extensions/gitlink/platforms.yml"
printf -- '---\nfilters: [gitlink]\n---\n\nIssue #1.\n' >"${tmp}/page.qmd"

log="$(cd "${tmp}" && "${QUARTO:-quarto}" render page.qmd --to html 2>&1 </dev/null)" || {
	printf '%s\n' "${log}" >&2
	exit 1
}
expect "a warning about the built-in platforms" "Failed to load built-in platforms" grep -qF -- "Failed to load built-in platforms" <<<"${log}"
expect "the page is written" "Issue #1." grep -qF -- "Issue #1." "${tmp}/page.html"
tap_done
