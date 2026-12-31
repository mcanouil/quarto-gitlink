#!/usr/bin/env bash
# Check that a pattern of a platform is read as written, not as Markdown.
# Set QUARTO to test another binary.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
quarto="${QUARTO:-quarto}"
tmp="$(mktemp -d)"
trap 'rm -rf "${tmp}"' EXIT

cp -R "${root}/_extensions" "${tmp}/_extensions"

# Each pattern holds characters that Markdown reads as markup.
cat >"${tmp}/custom.yml" <<'YAML'
# A comment with a ' quote.
platforms:
  example:
    display-name: Example
    base-url: https://git.example.com
    patterns:
      issue:
        - '([^/]+/[^/#]+)#(%d+)'
        - "T~(%d+)~"
        - 'Q_(%d+)_x_'
      merge-request: ["**(%d+)**", '`(%d+)`']
      commit: ["^(%x+)$"]
      user: '@(%w+)'
    url-formats:
      issue: "/{repo}/issues/{number}"
      merge-request: "/{repo}/merge-requests/{number}"
      pull: "/{repo}/merge-requests/{number}"
      commit: "/{repo}/commit/{sha}"
      user: "/{username}"
YAML

status=0

# check <platform> <reference as Markdown> <link address> <link text>
# The page is HTML, because Quarto 2 reads it with its own reader.
check() {
	{
		printf -- '---\nfilters: [gitlink]\nextensions:\n  gitlink:\n'
		printf '    platform: %s\n    repository-name: owner/repo\n' "$1"
		printf '    custom-platforms-file: custom.yml\n---\n\n%s\n' "$2"
	} >"${tmp}/page.qmd"
	(cd "${tmp}" && "${quarto}" render page.qmd --to html >render.log 2>&1 </dev/null) || {
		cat "${tmp}/render.log" >&2
		exit 1
	}
	if ! grep -q "<a href=\"$3\"[^>]*>$4</a>" "${tmp}/page.html"; then
		printf 'FAIL: %s %s gave no link "%s" to %s\n' "$1" "$2" "$4" "$3" >&2
		status=1
	fi
}

example='https://git.example.com/owner/repo'
check github 'o/r#1' 'https://github.com/o/r/issues/1' 'o/r#1'
check gitlab 'g/p!3' 'https://gitlab.com/g/p/-/merge_requests/3' 'g/p!3'
check example 'o/r#1' 'https://git.example.com/o/r/issues/1' 'o/r#1'
check example 'T\~2\~' "${example}/issues/2" '#2'
check example 'Q\_3\_x\_' "${example}/issues/3" '#3'
check example '\*\*4\*\*' "${example}/merge-requests/4" '!4'
# shellcheck disable=SC2016 # The backticks are Markdown, not a command.
check example '\`5\`' "${example}/merge-requests/5" '!5'

if [ "${status}" -eq 0 ]; then
	echo "OK: each pattern is read as written."
fi
exit "${status}"
