#!/bin/bash
set -euo pipefail
if [[ $# -ne 3 || $1 != --account || $2 != test || ( $3 != onboarding && $3 != editor && $3 != resize ) ]]; then
  echo "Usage: bash scripts/check-local-vnc-input.sh --account test onboarding|editor|resize" >&2
  exit 2
fi
cd "$(dirname "$0")/.."
work="$PWD/.build/local-vnc"
frameworks="$work/Padded Local VNC.app/Contents/Frameworks"
bridge="$work/agent-desktop-52d5f3f4779ecbfb18407dbe7fd0715dc88dc2b1/Sources/CVNCBridge/include/CVNCBridge.h"
if [[ ! -d "$frameworks" || ! -f "$work/bridge.o" || ! -f "$bridge" ]]; then
  echo "Build the local viewer first with bash scripts/build-local-vnc.sh." >&2
  exit 1
fi
staging="$(mktemp -d "$work/input-check.XXXXXX")"
trap 'rm -rf "$staging"' EXIT
mkdir "$staging/MacOS"
ln -s "$frameworks" "$staging/Frameworks"
xcrun swiftc -parse-as-library -O -D PADDED_TEST_PLAINTEXT -D PADDED_LIVE_INPUT_CHECK \
  -import-objc-header "$bridge" LocalVNC/*.swift Tests/LocalVNCInput/LiveInput.swift \
  "$work/bridge.o" -o "$staging/MacOS/check"
"$staging/MacOS/check" "$@"
