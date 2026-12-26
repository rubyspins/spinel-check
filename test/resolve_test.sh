#!/usr/bin/env bash
# Runs resolve.sh against a stub gh, so it needs no network.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp="$(mktemp -d)"
trap 'rm -rf "${tmp}"' EXIT
mkdir "${tmp}/bin"
A="$(printf 'a%.0s' {1..40})" B="$(printf 'b%.0s' {1..40})" C="$(printf 'c%.0s' {1..40})"
cat > "${tmp}/bin/gh" <<STUB
#!/usr/bin/env bash
case "\$2" in
  repos/matz/spinel/releases/latest) echo 2026.12.22.1 ;;
  repos/matz/spinel/commits/*) echo $A ;;
  repos/some/fork/commits/*) echo $B ;;
  repos/rubyspins/spinel/commits/edge) echo $B ;;
  repos/rubyspins/spinel/commits/$C) echo $C ;;
  repos/rubyspins/spin-road/releases/latest) echo v0.13.0 ;;
  repos/rubyspins/spin-road/contents/lib/road/version.rb?ref=v0.13.0)
    printf '  VERSION = "0.13.0"\n  SPINEL = "$C"\n  SPINEL_REPO = "x"\n' ;;
  *) echo "unexpected gh \$*" >&2; exit 1 ;;
esac
STUB
chmod +x "${tmp}/bin/gh"
export PATH="${tmp}/bin:${PATH}"
failures=0

# check NAME EXPECTED [VAR=value...]
check() {
  local name=$1 expected=$2 got
  shift 2
  got="$(env -u INPUT_VERSION -u INPUT_REF -u REPOSITORY -u SPINEL_FILE "$@" ./resolve.sh 2>/dev/null | tr '\n' ' ')" || got="error"
  if [[ "${got}" == "${expected}" ]]; then echo "ok   ${name}"
  else echo "FAIL ${name}: got '${got}', expected '${expected}'"; failures=1; fi
}
release="version=2026.12.22.1 repository=https://github.com/matz/spinel revision=${A} "
fork() { echo "version=$2 repository=https://github.com/$1 revision=$2 "; }

check "latest release by default" "${release}"
check "named release" "${release}" INPUT_VERSION=2026.12.22.1
check "ref of a fork" "$(fork some/fork "$B")" INPUT_REF=main REPOSITORY=some/fork
check "bad repository" error INPUT_REF=main REPOSITORY='some fork'
check "bad version" error INPUT_VERSION='a b'

pin() { echo "$1" > "${tmp}/pin"; }
file=SPINEL_FILE="${tmp}/pin"
pin 2026.12.22.1; check "file: release" "${release}" "${file}"
pin edge;         check "file: edge" "$(fork rubyspins/spinel "$B")" "${file}"
pin road;         check "file: road" "$(fork rubyspins/spinel "$C")" "${file}"
pin "$C";         check "file: commit" "$(fork rubyspins/spinel "$C")" "${file}"
pin main;         check "file: anything else" error "${file}"
pin edge;         check "a named version beats the file" "${release}" "${file}" INPUT_VERSION=2026.12.22.1
                  check "a ref beats the file" "$(fork some/fork "$B")" "${file}" INPUT_REF=main REPOSITORY=some/fork
                  check "no file" "${release}" SPINEL_FILE="${tmp}/none"

exit "${failures}"
