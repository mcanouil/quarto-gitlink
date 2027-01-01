#!/usr/bin/env bash
# Both sidebar widgets are set up on a page at each depth of the site.
set -euo pipefail

site="$(dirname "${EXTENSION_TEST_OUTPUT:?}")"
failures=0

# expect <page> <text>
expect() {
	grep -qF -- "$2" "${site}/$1" || {
		printf 'not ok - %s lacks %s\n' "$1" "$2"
		failures=$((failures + 1))
	}
}

expect index.html 'href="./#gitlink-widget"'
expect program/index.html 'href="../#gitlink-widget"'
expect program/index.html 'href="https://github.com/mcanouil/quarto-gitlink/issues/42"'
expect sessions/01-introduction-setup/index.html 'href="../../#gitlink-widget"'
expect sessions/02-authoring-essentials/index.html 'Link rewriting is disabled on this page, so #123 must stay plain text'
for page in index.html program/index.html sessions/01-introduction-setup/index.html sessions/02-authoring-essentials/index.html; do
	expect "${page}" 'id="gitlink-widget-config"'
	expect "${page}" 'widget.js'
done
[[ "${failures}" -eq 0 ]]
