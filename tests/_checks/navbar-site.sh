#!/usr/bin/env bash
# What the filter must and must not touch in the navigation and the metadata.
set -euo pipefail

# shellcheck source=tests/_extensions/mcanouil/extension-test/checks/lib.sh
source "$(dirname "${BASH_SOURCE[0]}")/../_extensions/mcanouil/extension-test/checks/lib.sh"

site="$(dirname "${EXTENSION_TEST_OUTPUT:?}")"

expect_present() {
	expect "$1" "$3 in $(basename "$2")" has "$2" "$3"
}

expect_absent() {
	expect "$1" "no $3 in $(basename "$2")" lacks "$2" "$3"
}

expect_count() {
	local found
	found="$({ grep -oF -- "$3" "$2" || true; } | wc -l | tr -d ' ')"
	expect "$1" "at least $4 of $3, found ${found}" test "${found}" -ge "$4"
}

index="${site}/index.html"
about="${site}/about.html"
bitbucket="${site}/bitbucket.html"

# Targets that go through an inline markdown-pipeline entry keep their URL.
expect_present "navbar item href" "${index}" \
	'<a class="nav-link" href="https://github.com/mcanouil">'
expect_present "navbar tool href" "${index}" \
	'href="https://github.com/mcanouil" title="GitHub" class="quarto-navigation-tool'
expect_present "about link href" "${about}" \
	'<a href="https://github.com/mcanouil" class="about-link"'
expect_present "og:description stays plain" "${about}" \
	'property="og:description" content="A description that holds a reference to #1, which Quarto puts in a meta tag."'
expect_present "description meta stays plain" "${about}" \
	'<meta name="description" content="A description that holds a reference to #1, which Quarto puts in a meta tag.">'
expect_present "subtitle reference is a link without a badge" "${about}" \
	'<p class="subtitle lead">Follow-up to <a href="https://github.com/mcanouil/quarto-gitlink/issues/1">#1</a></p>'
expect_present "title tag stays plain" "${about}" \
	'<title>About #1 – Gitlink Navbar Test</title>'
expect_absent "no badge text in a metadata value" "${about}" '#1GitHub'
expect_present "author outside the linked keys stays as written" "${about}" \
	'<p>Owner of #1 </p>'
expect_present "abstract reference is a link without a badge" "${about}" \
	'An abstract that closes <a href="https://github.com/mcanouil/quarto-gitlink/issues/1">#1</a>.</p>'
expect_present "Bitbucket multi-word reference in the title" "${bitbucket}" \
	'<h1 class="title">Fixes <a href="https://bitbucket.org/owner/repo/issues/1">issue #1</a></h1>'
expect_absent "no link text used as a target" "${index}" 'href="@'
expect_absent "no link text used as a target" "${about}" 'href="@'

# Body content and block entries still convert.
expect_count "body and footer references convert" "${index}" \
	'href="https://github.com/mcanouil/quarto-gitlink/issues/1"' 2
expect_present "reference converts on the about page" "${about}" \
	'href="https://github.com/mcanouil/quarto-gitlink/issues/1"'

# Known cost: a navigation entry text shares its envelope with the href.
expect_present "navbar item text stays plain" "${index}" \
	'<span class="menu-text">Issue #1</span>'

tap_done
