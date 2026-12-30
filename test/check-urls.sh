#!/usr/bin/env bash
# Check that a URL of each platform, built-in or custom, becomes a short link.
# Set QUARTO to test another binary.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
quarto="${QUARTO:-quarto}"
tmp="$(mktemp -d)"
trap 'rm -rf "${tmp}"' EXIT

cp -R "${root}/_extensions" "${tmp}/_extensions"

cat >"${tmp}/custom.yml" <<'YAML'
platforms:
  example:
    base-url: https://git.example.com
    patterns:
      issue: ["#(%d+)"]
      merge-request: ["!(%d+)"]
      commit: ["^(%x+)$"]
      user: "@(%w+)"
    url-formats:
      issue: "/{repo}/issues/{number}"
      merge-request: "/{repo}/merge-requests/{number}"
      pull: "/{repo}/merge-requests/{number}"
      commit: "/{repo}/commit/{sha}"
      user: "/{username}"
YAML

# Each line is '<address> <link text>'. A '-' means that the address stays as written.
cases='https://github.com/o/r/issues/1 o/r#1 (GitHub)
https://github.com/o/r/pull/2#discussion_r5 o/r#2 (comment) (GitHub)
https://github.com/o/r/commit/0123456789 o/r@0123456 (GitHub)
https://github.com/someone @someone (GitHub)
https://gitlab.com/group/project/-/merge_requests/3 group/project!3 (GitLab)
https://codeberg.org/o/r/pulls/4 o/r#4 (Codeberg)
https://gitea.com/owner/repo/issues/5 #5 (Gitea)
https://bitbucket.org/o/r/pull-requests/6 o/r#6 (Bitbucket)
https://bitbucket.org/o/r/commits/0123456789 o/r@0123456 (Bitbucket)
https://git.example.com/o/r/merge-requests/7 o/r!7 (Example)
https://git.example.com/o/r/commit/0123456789 o/r@0123456 (Example)
https://git.example.com/someone @someone (Example)
https://example.com/o/r/issues/8 -
xhttps://github.com/o/r/issues/9 -'

{
	printf -- '---\nfilters: [gitlink]\nextensions:\n  gitlink:\n'
	printf '    repository-name: owner/repo\n    custom-platforms-file: custom.yml\n---\n\n'
	while read -r address _; do
		printf '%s\n\n' "${address}"
	done <<<"${cases}"
} >"${tmp}/page.qmd"

(cd "${tmp}" && "${quarto}" render page.qmd --to commonmark >render.log 2>&1 </dev/null) || {
	cat "${tmp}/render.log" >&2
	exit 1
}

while read -r address text; do
	if [ "${text}" = '-' ]; then
		printf '%s\n' "${address}"
	else
		printf '[%s](%s)\n' "${text}" "${address}"
	fi
done <<<"${cases}" >"${tmp}/expected.md"

if ! diff "${tmp}/expected.md" <(
	awk -v RS= '{ gsub(/\n/, " "); gsub(/\\/, "") } 1' "${tmp}/page.md"
) >&2; then
	echo "FAIL: a URL did not give the expected link." >&2
	exit 1
fi
echo "OK: the URLs of each platform give the expected links."
