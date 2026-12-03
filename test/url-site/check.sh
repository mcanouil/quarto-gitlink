#!/usr/bin/env bash
# Render the URL test site and check how issue and pull request URLs are
# shortened: a comment URL reads `#N (comment)` and links to the comment, a URL
# with any other suffix after the number keeps its full text and target, a
# custom short reference that ends like a comment anchor links to the issue,
# and `normalize-links: false` leaves every URL alone.
set -euo pipefail

site_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
render_log="$(quarto render "${site_dir}" 2>&1)" || {
	printf '%s\n' "${render_log}" >&2
	exit 1
}

failures=0

report() {
	local status="${1}" label="${2}"
	printf '%-4s %s\n' "${status}" "${label}"
	if [[ "${status}" == "FAIL" ]]; then
		failures=$((failures + 1))
	fi
}

expect_in() {
	local label="${1}" file="${site_dir}/${2}" text="${3}"
	if [[ -f "${file}" ]] && grep -qF -- "${text}" "${file}"; then
		report "ok" "${label}"
	else
		report "FAIL" "${label}"
	fi
}

expect_not_in() {
	local label="${1}" file="${site_dir}/${2}" text="${3}"
	if [[ -f "${file}" ]] && ! grep -qF -- "${text}" "${file}"; then
		report "ok" "${label}"
	else
		report "FAIL" "${label}"
	fi
}

repo="https://github.com/quarto-dev/quarto-cli"

off="normalize-off.html"
expect_not_in "Off: no URL is shortened" "${off}" 'title="GitHub"'
expect_in "Off: URL in parentheses keeps its text" "${off}" "Text (${repo}/pull/1863#issuecomment-1215452392)"
expect_in "Off: URL attached to a parenthesis keeps its text" "${off}" "Text(${repo}/issues/1864)"

on="normalize-on.html"
expect_in "On: bare URL with another anchor stays as written" "${on}" "<p>Fragment bare: ${repo}/pull/1863#event-1215452392</p>"
expect_in "On: URL with another anchor in parentheses stays as written" "${on}" "Text (${repo}/issues/1864#event-1)</p>"
expect_in "On: autolink with another anchor keeps its text and target" "${on}" "href=\"${repo}/pull/1865#partial-timeline\" class=\"uri\">${repo}/pull/1865#partial-timeline</a>"
expect_not_in "On: files tab URL is not cut to the pull request" "${on}" "href=\"${repo}/pull/1866\""
expect_in "On: files tab URL keeps its target" "${on}" "href=\"${repo}/pull/1866/files\""
expect_in "On: URL with a trailing slash is shortened" "${on}" "href=\"${repo}/pull/12870\" title=\"GitHub\">#12870</a>"
expect_in "On: plain issue URL is shortened" "${on}" "href=\"${repo}/issues/1867\" title=\"GitHub\">#1867</a>"
expect_in "On: plain pull request URL in parentheses is shortened" "${on}" "href=\"${repo}/pull/1868\" title=\"GitHub\">#1868</a>"

comments="comments.html"
expect_in "Comment: issue comment is shortened and keeps its target" "${comments}" "href=\"${repo}/issues/10291#issuecomment-2227353027\" title=\"GitHub\">#10291 (comment)</a>"
expect_in "Comment: review in another repository names the repository" "${comments}" 'href="https://github.com/other/repo/pull/5#pullrequestreview-9" title="GitHub">other/repo#5 (comment)</a>'
expect_in "Comment: review comment autolink is shortened" "${comments}" "href=\"${repo}/pull/1865#discussion_r1\" title=\"GitHub\">#1865 (comment)</a>"
expect_in "Comment: comment in parentheses is shortened" "${comments}" "(<span><a href=\"${repo}/pull/1863#issuecomment-1215452392\" title=\"GitHub\">#1863 (comment)</a>"
expect_in "Comment: GitLab note is shortened" "${comments}" 'href="https://gitlab.com/owner/proj/-/merge_requests/4#note_42" title="GitLab">owner/proj!4 (comment)</a>'
expect_in "Comment: Bitbucket comment is shortened" "${comments}" 'href="https://bitbucket.org/owner/repo/pull-requests/6#comment-99" title="Bitbucket">owner/repo#6 (comment)</a>'
expect_not_in "Comment: another anchor is not shortened" "${comments}" "href=\"${repo}/issues/2"

expect_in "Comment: a short reference that looks like an anchor links to the issue" "custom-anchor.html" 'href="https://noteforge.example.org/other/proj/issues/5"'

if [[ "${failures}" -gt 0 ]]; then
	printf '\n%d check(s) failed.\n' "${failures}" >&2
	exit 1
fi

printf '\nAll checks passed.\n'
