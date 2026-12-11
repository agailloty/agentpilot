#!/bin/sh
# Install or upgrade agentpilot-runner on Linux (amd64 / arm64).
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/agailloty/agentpilot/main/scripts/install-runner.sh | sh
#   curl -fsSL https://raw.githubusercontent.com/agailloty/agentpilot/main/scripts/install-runner.sh | sh -s -- v0.2.0
set -eu

REPO="agailloty/agentpilot"
VERSION="${1:-${AGENTPILOT_VERSION:-latest}}"
INSTALL_DIR="${INSTALL_DIR:-}"

if [ "$VERSION" = "-h" ] || [ "$VERSION" = "--help" ]; then
    printf 'Usage: curl -fsSL https://raw.githubusercontent.com/%s/main/scripts/install-runner.sh | sh [-s -- <version>]\n' "$REPO"
    printf 'Env:   AGENTPILOT_VERSION (default: latest), INSTALL_DIR (default: /usr/local/bin or ~/.local/bin)\n'
    exit 0
fi

die() { printf 'error: %s\n' "$*" >&2; exit 1; }

OS="$(uname -s)"
ARCH="$(uname -m)"
[ "$OS" = "Linux" ] || die "unsupported OS '$OS' (Linux only; on Windows use install-runner.ps1)"
case "$ARCH" in
    x86_64|amd64)  GOARCH="amd64" ;;
    aarch64|arm64) GOARCH="arm64" ;;
    *)             die "unsupported architecture '$ARCH' (amd64/arm64 only)" ;;
esac

case "$VERSION" in
    latest) BASE_URL="https://github.com/${REPO}/releases/latest/download" ;;
    v*)     BASE_URL="https://github.com/${REPO}/releases/download/${VERSION}" ;;
    *)      BASE_URL="https://github.com/${REPO}/releases/download/v${VERSION}" ;;
esac

ASSET="agentpilot-runner_linux_${GOARCH}.tar.gz"

if [ -z "$INSTALL_DIR" ]; then
    if [ "$(id -u)" = "0" ] || [ -w "/usr/local/bin" ]; then
        INSTALL_DIR="/usr/local/bin"
    else
        INSTALL_DIR="$HOME/.local/bin"
    fi
fi

command -v curl >/dev/null 2>&1 || die "curl is required"
command -v tar  >/dev/null 2>&1 || die "tar is required"

sha256_of() {
    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum "$1" | awk '{print $1}'
    elif command -v shasum >/dev/null 2>&1; then
        shasum -a 256 "$1" | awk '{print $1}'
    elif command -v openssl >/dev/null 2>&1; then
        openssl dgst -sha256 -r "$1" | awk '{print $1}'
    else
        die "sha256sum, shasum, or openssl is required to verify the download"
    fi
}

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

printf 'Downloading %s (%s)...\n' "$ASSET" "$VERSION"
curl -fsSL --retry 3 --connect-timeout 15 -o "$TMP/checksums.txt" "$BASE_URL/checksums.txt" \
    || die "failed to download checksums.txt from $BASE_URL"
curl -fsSL --retry 3 --connect-timeout 15 -o "$TMP/$ASSET" "$BASE_URL/$ASSET" \
    || die "failed to download $ASSET from $BASE_URL"

EXPECTED="$(awk -v f="$ASSET" '$2 == f {print $1}' "$TMP/checksums.txt")"
[ -n "$EXPECTED" ] || die "$ASSET not found in checksums.txt"
ACTUAL="$(sha256_of "$TMP/$ASSET")"
[ "$EXPECTED" = "$ACTUAL" ] || die "SHA-256 mismatch (expected $EXPECTED, got $ACTUAL)"

tar -xzf "$TMP/$ASSET" -C "$TMP"
[ -f "$TMP/agentpilot-runner" ] || die "archive does not contain agentpilot-runner"

mkdir -p "$INSTALL_DIR"
DEST="$INSTALL_DIR/agentpilot-runner"
cp "$TMP/agentpilot-runner" "$DEST.tmp.$$"
chmod 755 "$DEST.tmp.$$"
mv -f "$DEST.tmp.$$" "$DEST"

INSTALLED="$("$DEST" --version 2>/dev/null || echo "agentpilot-runner")"
printf 'Installed %s to %s\n' "$INSTALLED" "$DEST"

case ":$PATH:" in
    *":$INSTALL_DIR:"*) ;;
    *) printf '\nAdd %s to your PATH:\n  export PATH="%s:$PATH"\n' "$INSTALL_DIR" "$INSTALL_DIR" ;;
esac

printf '\nStart the runner:\n  agentpilot-runner --server http://<SERVER_IP>:8080 --token <RUNNER_TOKEN> --roots ~/projects\n'
