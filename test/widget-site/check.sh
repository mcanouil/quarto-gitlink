#!/usr/bin/env bash
# Render the widget test site and check the `enabled` switch against the widget.
# `enabled: false` must leave ordinary references as plain text, and
# `widget.enabled: true` must still set up the widget on the same page.
set -euo pipefail

site_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
render_log="$(quarto render "${site_dir}" 2>&1)" || {
	printf '%s\n' "${render_log}" >&2
	exit 1
}

on_page="${site_dir}/_site/links.html"
off_page="${site_dir}/_site/widget-only.html"
failures=0

report() {
	local status="${1}" label="${2}"
	printf '%-4s %s\n' "${status}" "${label}"
	if [[ "${status}" == "FAIL" ]]; then
		failures=$((failures + 1))
	fi
}

expect_present() {
	local label="${1}" file="${2}" text="${3}"
	if grep -qF -- "${text}" "${file}"; then
		report "ok" "${label}"
	else
		report "FAIL" "${label}"
	fi
}

expect_absent() {
	local label="${1}" file="${2}" text="${3}"
	if grep -qF -- "${text}" "${file}"; then
		report "FAIL" "${label}"
	else
		report "ok" "${label}"
	fi
}

link='href="https://github.com/mcanouil/quarto-gitlink/issues/123"'

expect_present "default page rewrites #123" "${on_page}" "${link}"
expect_present "default page has the widget" "${on_page}" "gitlink-widget-config"
expect_present "widget data is safe in a script element" "${on_page}" 'Q\u0026A'
expect_absent "enabled false leaves #123 as text" "${off_page}" "${link}"
expect_present "enabled false keeps #123 as text" "${off_page}" "so #123 must stay plain text"
expect_present "enabled false still sets up the widget" "${off_page}" "gitlink-widget-config"

# A placeholder may be a full repository URL that ends with the fragment, so
# the link still leads to the repository when widget.js does not run.
expect_present "absolute placeholder keeps its URL" "${on_page}" \
	'href="https://github.com/mcanouil/quarto-gitlink#gitlink-widget"'
expect_present "bare placeholder still renders" "${on_page}" 'href="./#gitlink-widget"'

if [[ "${failures}" -gt 0 ]]; then
	exit 1
fi
