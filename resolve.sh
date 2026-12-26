#!/usr/bin/env bash
# Decides which Spinel to install and prints version=, repository= and revision= lines.
# Reads INPUT_VERSION, INPUT_REF and REPOSITORY, and asks GitHub through gh. When they name
# nothing, the one line of SPINEL_FILE does: a matz/spinel release, or in rubyspins/spinel
# "edge", "road" (what the latest Spin Road release pins) or a full commit SHA.
set -euo pipefail

fail() { echo "::error::$1" >&2; exit 1; }

FORK="rubyspins/spinel"
if [[ -z "${INPUT_REF:-}" && "${INPUT_VERSION:-latest}" == "latest" && -f "${SPINEL_FILE:-}" ]]; then
  pin="$(tr -d '[:space:]' < "${SPINEL_FILE}")"
  if [[ "${pin}" == "edge" || "${pin}" =~ ^[0-9a-f]{40}$ ]]; then
    INPUT_REF="${pin}" REPOSITORY="${FORK}"
  elif [[ "${pin}" == "road" ]]; then
    tag="$(gh api repos/rubyspins/spin-road/releases/latest --jq .tag_name)"
    INPUT_REF="$(gh api "repos/rubyspins/spin-road/contents/lib/road/version.rb?ref=${tag}" \
      -H 'Accept: application/vnd.github.raw' | sed -n 's/^  SPINEL = "\([0-9a-f]*\)".*/\1/p')"
    [[ "${INPUT_REF}" =~ ^[0-9a-f]{40}$ ]] || fail "No Road::SPINEL in spin-road ${tag}"
    REPOSITORY="${FORK}"
  elif [[ "${pin}" =~ ^[0-9]{4}(\.[0-9]+)+$ ]]; then
    INPUT_VERSION="${pin}"
  else
    fail "${SPINEL_FILE} must hold a release, edge, road or a full commit SHA, not '${pin}'"
  fi
fi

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
