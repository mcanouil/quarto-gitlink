#!/usr/bin/env bash
# Both sidebar widgets are set up on a page at each depth of the site.
set -euo pipefail

# shellcheck source=tests/_extensions/mcanouil/extension-test/checks/lib.sh
source "$(dirname "${BASH_SOURCE[0]}")/../_extensions/mcanouil/extension-test/checks/lib.sh"

site="$(dirname "${EXTENSION_TEST_OUTPUT:?}")"

# expect_present <page> <text>
expect_present() {
	expect "$1 holds $2" "$2" has "${site}/$1" "$2"
}

expect_present index.html 'href="./#gitlink-widget"'
expect_present program/index.html 'href="../#gitlink-widget"'
expect_present program/index.html 'href="https://github.com/mcanouil/quarto-gitlink/issues/42"'
expect_present sessions/01-introduction-setup/index.html 'href="../../#gitlink-widget"'
expect_present sessions/02-authoring-essentials/index.html 'Link rewriting is disabled on this page, so #123 must stay plain text'
for page in index.html program/index.html sessions/01-introduction-setup/index.html sessions/02-authoring-essentials/index.html; do
	expect_present "${page}" 'id="gitlink-widget-config"'
	expect_present "${page}" 'widget.js'
done
tap_done
