#!/usr/bin/env bash
# Builds MarkText.app on an Apple Silicon Mac; use it through `make mac-build`
# or `make mac-install`.
#
# Node.js and pnpm are kept in ~/Library/Caches/marktext-build, so whatever
# versions the system has are neither needed nor changed. The only requirement
# is Apple's Command Line Tools.
set -euo pipefail

NODE_VERSION='22.23.2'
CACHE="${HOME}/Library/Caches/marktext-build"
NODE_NAME="node-v${NODE_VERSION}-darwin-arm64"
APP='dist/mac-arm64/MarkText.app'
TARGET='/Applications/MarkText.app'

die() {
  echo "build-macos.sh: $*" >&2
  exit 1
}

install=0
case "${1:-}" in
  '') ;;
  --install) install=1 ;;
  *) die "unknown option: $1" ;;
esac

[ "$(uname -s)" = 'Darwin' ] || die 'this target only works on macOS'
[ "$(uname -m)" = 'arm64' ] || die 'only Apple Silicon is supported (in Terminal, turn off "Open using Rosetta")'
xcode-select -p > /dev/null 2>&1 || die 'Command Line Tools are missing; run: xcode-select --install'

check_not_running() {
  if pgrep -x MarkText > /dev/null; then
    die 'MarkText is running; quit it and run the command again'
  fi
}
[ "$install" = 0 ] || check_not_running

cd "$(dirname "$0")/.."

if [ ! -x "${CACHE}/${NODE_NAME}/bin/node" ]; then
  echo "Downloading Node.js ${NODE_VERSION} ..."
  mkdir -p "$CACHE"
  download="$(mktemp -d "${CACHE}/download.XXXXXX")"
  trap 'rm -rf "$download"' EXIT
  base="https://nodejs.org/dist/v${NODE_VERSION}"
  curl -fL --progress-bar -o "${download}/${NODE_NAME}.tar.gz" "${base}/${NODE_NAME}.tar.gz"
  curl -fsSL -o "${download}/SHASUMS256.txt" "${base}/SHASUMS256.txt"
  (cd "$download" && grep " ${NODE_NAME}.tar.gz\$" SHASUMS256.txt | shasum -a 256 -c -)
  tar -xzf "${download}/${NODE_NAME}.tar.gz" -C "$download"
  rm -rf "${CACHE:?}/${NODE_NAME}"
  mv "${download}/${NODE_NAME}" "${CACHE}/${NODE_NAME}"
fi

export PATH="${CACHE}/${NODE_NAME}/bin:${PATH}"
export COREPACK_ENABLE_DOWNLOAD_PROMPT=0
corepack enable

# Electron's V8 headers need C++20.
export CXXFLAGS='-std=gnu++20 -stdlib=libc++'
# Sign ad-hoc even if the keychain holds some unrelated certificate.
export CSC_IDENTITY_AUTO_DISCOVERY=false

# CI=true keeps pnpm from asking questions and from touching the lockfile.
CI=true pnpm install --frozen-lockfile
pnpm run build:mac:arm64
codesign --verify --deep --strict "$APP"
echo "Built ${APP}"

if [ "$install" = 1 ]; then
  check_not_running
  # Copy first, so a failed copy leaves the installed app in place.
  rm -rf "${TARGET}.new"
  ditto "$APP" "${TARGET}.new"
  rm -rf "$TARGET"
  mv "${TARGET}.new" "$TARGET"
  echo "Installed ${TARGET}"
  open "$TARGET"
fi
