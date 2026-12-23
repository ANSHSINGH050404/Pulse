#!/bin/sh
set -eu

VERSION="${PULSE_VERSION:-0.1.0}"
REPO="ANSHSINGH050404/Pulse"
ASSET="pulse-v${VERSION}-linux-x86_64.tar.gz"
BASE_URL="https://github.com/${REPO}/releases/download/v${VERSION}"
INSTALL_DIR="${PULSE_INSTALL_DIR:-${HOME:-}/.local/bin}"

fail() {
    printf 'error: %s\n' "$*" >&2
    exit 1
}

[ -n "${INSTALL_DIR}" ] || fail "HOME is not set; set PULSE_INSTALL_DIR to choose an install directory"
[ "$(uname -s)" = "Linux" ] || fail "Pulse only supports Linux"
case "$(uname -m)" in
    x86_64 | amd64) ;;
    *) fail "Pulse only supports x86-64 Linux (found $(uname -m))" ;;
esac

command -v curl >/dev/null 2>&1 || fail "curl is required"
command -v tar >/dev/null 2>&1 || fail "tar is required"
command -v sha256sum >/dev/null 2>&1 || fail "sha256sum is required"
command -v install >/dev/null 2>&1 || fail "install is required"

glibc_version=$(getconf GNU_LIBC_VERSION 2>/dev/null | awk '{print $2}') || glibc_version=""
[ -n "${glibc_version}" ] || fail "glibc-based Linux is required (glibc 2.34 or newer)"
if ! awk -v v="${glibc_version}" 'BEGIN { split(v, a, "."); exit !(a[1] > 2 || (a[1] == 2 && a[2] >= 34)) }'; then
    fail "glibc 2.34 or newer is required (found ${glibc_version})"
fi

tmpdir=$(mktemp -d "${TMPDIR:-/tmp}/pulse-install.XXXXXX") || fail "could not create temporary directory"
trap 'rm -rf "$tmpdir"' EXIT HUP INT TERM

printf 'Downloading Pulse v%s...\n' "${VERSION}"
curl -fsSL --retry 3 --proto '=https' --tlsv1.2 \
    "${BASE_URL}/${ASSET}" -o "${tmpdir}/${ASSET}" || fail "failed to download ${ASSET}"
curl -fsSL --retry 3 --proto '=https' --tlsv1.2 \
    "${BASE_URL}/SHA256SUMS" -o "${tmpdir}/SHA256SUMS" || fail "failed to download SHA256SUMS"

if ! (cd "${tmpdir}" && sha256sum -c SHA256SUMS); then
    fail "checksum verification failed"
fi

tar -xzf "${tmpdir}/${ASSET}" -C "${tmpdir}" || fail "failed to extract ${ASSET}"
mkdir -p "${INSTALL_DIR}" || fail "could not create ${INSTALL_DIR}"
install -m 0755 "${tmpdir}/pulse-v${VERSION}-linux-x86_64/pulse" "${INSTALL_DIR}/pulse"
"${INSTALL_DIR}/pulse" --version >/dev/null 2>&1 || fail "installed binary failed to run"

printf 'Installed Pulse v%s to %s/pulse\n' "${VERSION}" "${INSTALL_DIR}"
case ":${PATH}:" in
    *":${INSTALL_DIR}:"*) ;;
    *)
        printf 'Add %s to your PATH:\n  export PATH="%s:$PATH"\n' "${INSTALL_DIR}" "${INSTALL_DIR}"
        ;;
esac
