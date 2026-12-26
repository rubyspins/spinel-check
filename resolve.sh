#!/usr/bin/env bash
# Decides which Spinel to install and prints version=, repository= and revision= lines.
# Reads INPUT_VERSION, INPUT_REF and REPOSITORY, and asks GitHub through gh.
set -euo pipefail

fail() { echo "::error::$1" >&2; exit 1; }

if [[ -n "${INPUT_REF:-}" ]]; then
  repo="${REPOSITORY}"
  [[ "${repo}" =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]] || fail "Invalid Spinel repository: '${repo}'"
  version="$(gh api "repos/${repo}/commits/${INPUT_REF}" --jq .sha)"
  revision="${version}"
else
  repo="matz/spinel"
  version="${INPUT_VERSION:-latest}"
  if [[ "${version}" == "latest" ]]; then
    version="$(gh api repos/matz/spinel/releases/latest --jq .tag_name)"
  fi
  [[ "${version}" =~ ^[A-Za-z0-9._-]+$ ]] || fail "Invalid Spinel version: '${version}'"
  revision="$(gh api "repos/matz/spinel/commits/${version}" --jq .sha)"
fi
[[ "${revision}" =~ ^[0-9a-f]{40}$ ]] || fail "Invalid Spinel commit revision: '${revision}'"

echo "version=${version}"
echo "repository=https://github.com/${repo}"
echo "revision=${revision}"
