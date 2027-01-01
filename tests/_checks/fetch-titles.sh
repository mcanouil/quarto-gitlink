#!/usr/bin/env bash
# Check what 'fetch-titles' hands to curl. A stub curl records its arguments,
# so no request leaves the machine.
# Set QUARTO to test another binary.
set -euo pipefail

root="$(cd "$(dirname "$0")/../.." && pwd)"
quarto="${QUARTO:-quarto}"
tmp="$(mktemp -d)"
trap 'rm -rf "${tmp}"' EXIT

mkdir -p "${tmp}/bin" "${tmp}/site"
cp -R "${root}/_extensions" "${tmp}/site/_extensions"

cat >"${tmp}/bin/curl" <<'STUB'
#!/bin/sh
printf '%s\n' "$@" '<end>' >>"${CURL_LOG}"
for argument; do
	case "${argument}" in
	*/missing) exit 22 ;;
	esac
done
printf '<html><title>Stub title</title></html>\n'
STUB
chmod +x "${tmp}/bin/curl"

fail=0

# render <fetch-titles> <autolink address>...
render() {
	local fetch="$1" address
	shift
	{
		printf -- '---\nfilters: [gitlink]\nextensions:\n  gitlink:\n'
		printf '    repository-name: owner/repo\n    fetch-titles: %s\n---\n\n' "${fetch}"
		for address in "$@"; do
			printf '<%s>\n\n' "${address}"
		done
	} >"${tmp}/site/page.qmd"
	: >"${tmp}/curl.log"
	(cd "${tmp}/site" && CURL_LOG="${tmp}/curl.log" PATH="${tmp}/bin:${PATH}" \
		"${quarto}" render page.qmd --to html >"${tmp}/render.log" 2>&1 </dev/null) || {
			cat "${tmp}/render.log" >&2
			exit 1
		}
}

# expect_calls <address>...: curl ran once for each address, in this order.
# The first failed fetch adds one 'curl --version' call, to check that curl is there.
expect_calls() {
	local address checked=0
	: >"${tmp}/expected.log"
	for address in "$@"; do
		printf '%s\n' -fsL --globoff --max-time 5 -A quarto-gitlink -- "${address}" '<end>' >>"${tmp}/expected.log"
		if [[ "${address}" == */missing && "${checked}" -eq 0 ]]; then
			printf '%s\n' --version '<end>' >>"${tmp}/expected.log"
			checked=1
		fi
	done
	if ! diff "${tmp}/expected.log" "${tmp}/curl.log" >&2; then
		echo "FAIL: curl did not get the expected arguments." >&2
		fail=1
	fi
}

# Each address is written as Pandoc passes it to the filter.
# shellcheck disable=SC2016 # an address holds a literal $(pwd)
addresses=(
	'https://github.com/owner/repo/issues/1?a=$(pwd)'
	'https://github.com/owner/repo/issues/2?a=%60pwd%60'
	'https://github.com/owner/repo/issues/3;pwd'
	'https://github.com/owner/repo/issues/4?a=%22b'
	"https://github.com/owner/repo/issues/5?a='b"
	'https://gitlab.com/group/project/-/issues/6?a=1&b=*'
)
render true "${addresses[@]}" "${addresses[0]}"
expect_calls "${addresses[@]}"
if ! grep -q 'Stub title' "${tmp}/site/page.html"; then
	echo "FAIL: the page does not show the fetched title." >&2
	fail=1
fi

render true 'https://example.com/page' 'https://github.com.example.com/owner/repo' \
	'https://github.com/owner/missing' 'https://github.com/other/missing'
expect_calls 'https://github.com/owner/missing' 'https://github.com/other/missing'
if grep -q 'Stub title' "${tmp}/site/page.html"; then
	echo "FAIL: a failed fetch or another host gave a title." >&2
	fail=1
fi

render false "${addresses[@]}"
expect_calls

if [ "${fail}" -eq 0 ]; then
	echo "OK: fetch-titles passes each address to curl as written."
fi
exit "${fail}"
