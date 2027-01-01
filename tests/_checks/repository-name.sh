#!/usr/bin/env bash
# Check the repository name that the filter reads from the git remote.
#
# Set QUARTO to test another binary.
set -euo pipefail

# shellcheck source=tests/_extensions/mcanouil/extension-test/checks/lib.sh
source "$(dirname "${BASH_SOURCE[0]}")/../_extensions/mcanouil/extension-test/checks/lib.sh"

root="$(cd "$(dirname "$0")/../.." && pwd)"
quarto="${QUARTO:-quarto}"
tmp="$(mktemp -d)"
trap 'rm -rf "${tmp}"' EXIT

cp -R "${root}/_extensions" "${tmp}/_extensions"
git -C "${tmp}" init --quiet
git -C "${tmp}" remote add origin https://example.com/owner/repo.git

# check <remote> <platform> <base-url or -> <reference> <expected link>
check() {
	git -C "${tmp}" remote set-url origin "$1"
	{
		printf -- '---\nfilters: [gitlink]\nextensions:\n  gitlink:\n'
		printf '    platform: %s\n' "$2"
		[ "$3" = '-' ] || printf '    base-url: %s\n' "$3"
		printf -- '---\n\n%s\n' "$4"
	} >"${tmp}/page.qmd"
	(cd "${tmp}" && "${quarto}" render page.qmd --to commonmark >render.log 2>&1 </dev/null) || {
		cat "${tmp}/render.log" >&2
		exit 1
	}
	local actual
	actual="$(awk -v RS= '{ gsub(/\n/, " "); gsub(/\\/, "") } 1' "${tmp}/page.md")"
	expect "$2, $1, $4" "$5, got ${actual}" test "${actual}" = "$5"
}

check 'https://user:not-a-token@github.com/owner/owner.github.io.git' github - '#1' \
	'[#1 (GitHub)](https://github.com/owner/owner.github.io/issues/1)'
check 'git@gitlab.com:group/sub/project.git' gitlab - '#1' \
	'[#1 (GitLab)](https://gitlab.com/group/sub/project/-/issues/1)'
check 'git@gitlab.com:group/sub/project.git' gitlab - 'someone@0123456789' \
	'[someone@0123456 (GitLab)](https://gitlab.com/someone/project/-/commit/0123456789)'
check 'https://git.example.com/gitea/owner/repo.git' gitea https://git.example.com/gitea '#1' \
	'[#1 (Gitea)](https://git.example.com/gitea/owner/repo/issues/1)'
check 'git@git.example.com:owner/repo.git' gitea https://git.example.com/gitea '#1' \
	'[#1 (Gitea)](https://git.example.com/gitea/owner/repo/issues/1)'
# Over SSH the path holds no sub-path, so an owner of the same name stays.
check 'git@git.example.com:gitea/repo.git' gitea https://git.example.com/gitea '#1' \
	'[#1 (Gitea)](https://git.example.com/gitea/gitea/repo/issues/1)'

tap_done
