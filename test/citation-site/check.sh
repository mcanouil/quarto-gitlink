#!/usr/bin/env bash
# Render the citation test site and check that bibliography citations stay
# citations while Git hosting mentions become links.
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

html="sub/index.html"
expect_in "HTML: citation with an underscore stays a citation" "${html}" "Canouil et al., 2020"
expect_in "HTML: cited reference is in the reference list" "${html}" 'id="ref-canouil_nacho_2020"'
expect_not_in "HTML: citation is not turned into a user link" "${html}" 'href="https://github.com/canouil"'
expect_in "HTML: user mention becomes a link" "${html}" 'href="https://github.com/mcanouil"'
expect_in "HTML: id listed in mentions becomes a link" "${html}" 'href="https://github.com/jdoe"'
expect_not_in "HTML: id listed in mentions is not in the reference list" "${html}" 'id="ref-jdoe"'
expect_not_in "HTML: unknown key with an underscore is not a partial user link" "${html}" 'href="https://github.com/smith"'
expect_in "HTML: bracketed mention is a link" "${html}" 'href="https://github.com/bracketuser"'
expect_not_in "HTML: bracketed mention has no brackets in the link text" "${html}" '[@bracketuser]'
expect_in "HTML: prefixed mention is a link" "${html}" 'href="https://github.com/prefixuser"'
expect_in "HTML: prefix stays as text" "${html}" 'Prefixed see '
expect_in "HTML: locator mention is a link" "${html}" 'href="https://github.com/locatoruser"'
expect_in "HTML: locator stays as text" "${html}" '</span>, p.&nbsp;3'
expect_in "HTML: suppress-author mention is a link" "${html}" 'href="https://github.com/suppressuser"'
expect_not_in "HTML: id ending with a hyphen is not a link" "${html}" 'href="https://github.com/endhyphen'
expect_in "HTML: in-text locator is separated from the link" "${html}" '</span> p.&nbsp;3'
expect_in "HTML: in-text note in brackets is separated from the link" "${html}" '</span> (see above)'
expect_in "HTML: closing bracket in a suffix follows the link" "${html}" '</span>).</p>'
expect_in "HTML: emphasised suffix is separated from the link" "${html}" '</span> <em>see also</em>'
expect_in "HTML: first of several mentions is a link" "${html}" 'href="https://github.com/multia"'
expect_in "HTML: second of several mentions is a link" "${html}" 'href="https://github.com/multib"'
expect_in "HTML: several mentions are joined with a semicolon" "${html}" '</span>; <span>'
expect_not_in "HTML: mixed citation is not a link" "${html}" 'href="https://github.com/mixeduser"'
expect_in "HTML: mixed citation stays a citation" "${html}" 'mixeduser?'
expect_in "HTML: fork commit from a hyphenated user is a link" "${html}" 'href="https://github.com/jane-doe/quarto-gitlink/commit/1a2b3c4d"'

percent="percent.html"
expect_in "Percent: mention listed in mentions is a link" "${percent}" 'href="https://github.com/team%dev"'
expect_in "Percent: issue URL in an encoded repository is a link" "${percent}" 'href="https://github.com/my%25org/repo/issues/5"'
expect_in "Percent: commit URL in an encoded repository is a link" "${percent}" 'href="https://github.com/my%25org/repo/commit/1a2b3c4d5e"'

tex="sub/index.tex"
expect_in "LaTeX: citation with an underscore stays a citation" "${tex}" "Canouil et al., 2020"
expect_not_in "LaTeX: citation is not turned into a user link" "${tex}" '{https://github.com/canouil}'
expect_in "LaTeX: user mention becomes a link" "${tex}" '{https://github.com/mcanouil}'
expect_in "LaTeX: id listed in mentions becomes a link" "${tex}" '{https://github.com/jdoe}'
expect_not_in "LaTeX: unknown key with an underscore is not a partial user link" "${tex}" '{https://github.com/smith}'
expect_in "LaTeX: bracketed mention is a link" "${tex}" '{https://github.com/bracketuser}'
expect_in "LaTeX: prefixed mention is a link" "${tex}" '{https://github.com/prefixuser}'
expect_not_in "LaTeX: id ending with a hyphen is not a link" "${tex}" '{https://github.com/endhyphen'

typ="typst.typ"
expect_in "Typst: citation with an underscore stays a citation" "${typ}" "@canouil_nacho_2020"
expect_not_in "Typst: citation is not turned into a user link" "${typ}" '"https://github.com/canouil"'
expect_in "Typst: user mention becomes a link" "${typ}" '"https://github.com/mcanouil"'
expect_in "Typst: id listed in mentions becomes a link" "${typ}" '"https://github.com/jdoe"'
expect_in "Typst: prefixed mention is a link" "${typ}" '"https://github.com/prefixuser"'
expect_in "Typst: several mentions are links" "${typ}" '"https://github.com/multib"'

gitlab="gitlab.html"
expect_in "GitLab: underscore mention is a full link" "${gitlab}" 'href="https://gitlab.com/john_doe"'
expect_in "GitLab: underscore profile URL is a link" "${gitlab}" 'href="https://gitlab.com/jane_roe"'
expect_not_in "GitLab: id ending with an underscore is not a link" "${gitlab}" 'href="https://gitlab.com/trailing'

custom="custom.html"
expect_in "Custom: anchored pattern still links" "${custom}" 'href="https://forge.example.org/alice"'
expect_not_in "Custom: anchored pattern rejects a partial id" "${custom}" 'href="https://forge.example.org/alice_x"'
expect_in "Custom: custom issue pattern links" "${custom}" 'href="https://forge.example.org/owner/repo/issues/42"'
expect_in "Custom: capture made only of escapes links" "${custom}" 'href="https://forge.example.org/owner/repo/issues/12"'
expect_in "Custom: pattern with a back-reference to a closed capture links" "${custom}" 'href="https://forge.example.org/owner/repo/issues/5"'
expect_in "Custom: custom commit pattern links" "${custom}" 'href="https://forge.example.org/owner/repo/commit/1a2b3c4d"'
expect_in "Custom: built-in issue form still links" "${custom}" 'href="https://forge.example.org/owner/repo/issues/7"'
expect_in "Custom: built-in merge request form still links" "${custom}" 'href="https://forge.example.org/owner/repo/merge_requests/8"'
expect_in "Custom: built-in bare commit still links" "${custom}" 'href="https://forge.example.org/owner/repo/commit/1a2b3c4d5e"'
expect_in "Custom: built-in cross-repository issue still links" "${custom}" 'href="https://forge.example.org/other/proj/issues/9"'

expect_log() {
	local label="${1}" text="${2}"
	if grep -qF -- "${text}" <<<"${render_log}"; then
		report "ok" "${label}"
	else
		report "FAIL" "${label}"
	fi
}

expect_not_log() {
	local label="${1}" text="${2}"
	if grep -qF -- "${text}" <<<"${render_log}"; then
		report "FAIL" "${label}"
	else
		report "ok" "${label}"
	fi
}

expect_not_log "Schema: a custom platform name is accepted" "platform: must be one of"
expect_log "Schema: issue pattern with three captures is rejected" 'Issue pattern must have one or two capture groups'
expect_log "Schema: issue pattern with a position capture is rejected" 'Issue pattern must have one or two capture groups: ()#(%d+)'
expect_log "Schema: user pattern given as a list is rejected" 'User pattern must be a single string'
expect_log "Schema: user pattern without @ is rejected" 'User pattern must start with "@"'
if [[ "$(grep -cF -- 'User pattern must have exactly one capture group' <<<"${render_log}")" -eq 4 ]]; then
	report "ok" "Schema: user patterns with no capture, a position capture, or two captures are rejected"
else
	report "FAIL" "Schema: user patterns with no capture, a position capture, or two captures are rejected"
fi
expect_log "Schema: issue pattern with an unmatched closing bracket is rejected" 'Invalid Lua regex in issue[1]: invalid pattern capture'
expect_log "Schema: issue pattern with an unclosed capture is rejected" 'Invalid Lua regex in issue[2]: unfinished capture'
expect_log "Schema: issue pattern ending with % is rejected" "Invalid Lua regex in issue[3]: malformed pattern (ends with '%')"
expect_log "Schema: issue pattern with an unclosed set is rejected" "Invalid Lua regex in issue[4]: malformed pattern (missing ']')"
expect_log "Schema: issue pattern with a short %b is rejected" "Invalid Lua regex in issue[5]: malformed pattern (missing arguments to '%b')"
expect_log "Schema: issue pattern with %f and no set is rejected" "Invalid Lua regex in issue[6]: missing '[' after '%f' in pattern"
expect_log "Schema: issue pattern with a back-reference to a missing capture is rejected" 'Invalid Lua regex in issue[7]: invalid capture index %2'
expect_log "Schema: issue pattern with a back-reference to an open capture is rejected" 'Invalid Lua regex in issue[8]: invalid capture index %1'
expect_not_in "Schema: invalid user patterns give no mention link" "bad-user.html" 'href="https://forge.example.org/alice"'
expect_not_in "Schema: invalid user patterns do not fall back to GitHub links" "bad-user.html" 'href="https://github.com/alice"'
expect_log "Schema: platform from a rejected file is reported as unsupported" "(W) [gitlink] Unsupported platform: 'listuser'"
expect_log "Missing file: the load failure is reported" "(W) [gitlink] Failed to load custom platforms from 'does-not-exist.yml'"
expect_not_log "Missing file: the built-in platform is still supported" "Unsupported platform: 'github'"
expect_in "Missing file: issue links with the built-in platform" "missing-platforms.html" 'href="https://github.com/quarto-dev/quarto-cli/issues/1863"'
expect_in "Missing file: mention links with the built-in platform" "missing-platforms.html" 'href="https://github.com/cderv"'
expect_in "Custom file: issue links with a built-in platform" "custom-builtin.html" 'href="https://github.com/quarto-dev/quarto-cli/issues/1863"'
expect_in "Custom file: mention links with a built-in platform" "custom-builtin.html" 'href="https://github.com/cderv"'

typ_root="typst-root.typ"
expect_in "Typst, path from the project root: citation stays a citation" "${typ_root}" "@canouil_nacho_2020"
expect_not_in "Typst, path from the project root: citation is not turned into a user link" "${typ_root}" '"https://github.com/canouil"'
expect_in "Typst, path from the project root: user mention becomes a link" "${typ_root}" '"https://github.com/mcanouil"'

# The built-in platforms file ships with the extension, so a copy without it is
# the only way to reach the failure to read it.
broken="$(mktemp -d)"
trap 'rm -rf "${broken}"' EXIT
cp -R "${site_dir}/../../_extensions" "${broken}/_extensions"
rm "${broken}/_extensions/gitlink/platforms.yml"
printf -- '---\ntitle: "No built-in platforms"\nfilters:\n  - gitlink\n---\n\nIssue #1.\n' >"${broken}/page.qmd"
if broken_log="$(quarto render "${broken}/page.qmd" 2>&1)" &&
	grep -qF -- "(W) [gitlink] Failed to load built-in platforms" <<<"${broken_log}" &&
	grep -qF -- "Issue #1." "${broken}/page.html"; then
	report "ok" "No built-in platforms: a warning, and the page is written"
else
	report "FAIL" "No built-in platforms: a warning, and the page is written"
fi

if [[ "${failures}" -gt 0 ]]; then
	printf '\n%d check(s) failed.\n' "${failures}" >&2
	exit 1
fi

printf '\nAll checks passed.\n'
