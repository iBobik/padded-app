#!/bin/bash
set -euo pipefail
if [[ $# -lt 3 || $1 != --account || $2 != test ]] ||
   [[ ! ( $# -eq 3 && ( $3 == onboarding || $3 == editor || $3 == resize ) ) &&
      ! ( $# -eq 6 && $3 == clone ) ]]; then
  echo "Usage: bash scripts/check-padded-input.sh --account test onboarding|editor|resize|clone [directory host-uid challenge]" >&2
  exit 2
fi
cd "$(dirname "$0")/.."
work="${PADDED_LIVE_BUILD_DIR:-$PWD/.build/padded}"
frameworks="$work/Padded.app/Contents/Frameworks"
if [[ -n ${PADDED_LIVE_BUILD_DIR:-} && -d "$work/Padded Test.app/Contents/Frameworks" ]]; then
  frameworks="$work/Padded Test.app/Contents/Frameworks"
fi
bridge="$work/agent-desktop-52d5f3f4779ecbfb18407dbe7fd0715dc88dc2b1/Sources/CVNCBridge/include/CVNCBridge.h"
if [[ ! -d "$frameworks" || ! -f "$work/bridge.o" || ! -f "$bridge" ]]; then
  echo "Build the local viewer first with bash scripts/build-padded.sh." >&2
  exit 1
fi
staging="$(mktemp -d "$work/input-check.XXXXXX")"
trap 'rm -rf "$staging"' EXIT
mkdir "$staging/MacOS"
ln -s "$frameworks" "$staging/Frameworks"
xcrun swiftc -parse-as-library -O -lbsm -D PADDED_TEST_PLAINTEXT -D PADDED_LIVE_INPUT_CHECK \
  -import-objc-header "$bridge" Padded/*.swift Tests/PaddedInput/LiveInput.swift \
  "$work/bridge.o" "$work/clipboard-files.o" -o "$staging/MacOS/check"
"$staging/MacOS/check" "$@"
