#!/usr/bin/env bash
# `enabled: false` leaves references as text, and the widget is still set up.
set -euo pipefail

failures=0
site="$(dirname "${EXTENSION_TEST_OUTPUT:?}")"

report() {
	local status="${1}" label="${2}"
	if [[ "${status}" == "not ok" ]]; then
		failures=$((failures + 1))
		printf 'not ok - %s\n' "${label}"
	fi
}
on_page="${site}/links.html"
off_page="${site}/widget-only.html"

expect_present() {
	local label="${1}" file="${2}" text="${3}"
	if grep -qF -- "${text}" "${file}"; then
		report "ok" "${label}"
	else
		report "not ok" "${label}"
	fi
}

expect_absent() {
	local label="${1}" file="${2}" text="${3}"
	if grep -qF -- "${text}" "${file}"; then
		report "not ok" "${label}"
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

expect_present "the Codeberg page targets Codeberg" "${site}/codeberg.html" 'https://codeberg.org/forgejo/forgejo'
expect_absent "Codeberg has no Discussions entry" "${site}/codeberg.html" '"label":"Discussions"'
[[ "${failures}" -eq 0 ]]
