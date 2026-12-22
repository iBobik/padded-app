#!/bin/bash
# Build the test-only bridge after build-padded.sh --adhoc.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/padded-source-archives.sh
work=.build/padded-adhoc
src="$work/agent-desktop-$agent_revision"
bridge="$src/Sources/CVNCBridge"
lib="$src/.build/session-library"
flags=()
case ${1:-} in
  --codemagic)
    export MACOSX_DEPLOYMENT_TARGET=27.0
    flags=(-D PADDED_CODEMAGIC -target arm64-apple-macos27.0 Tests/PaddedVM/SetupAssistant.swift)
    if [[ ${PADDED_DISPLAY_LAB:-0} == 1 ]]; then flags+=(-D PADDED_DISPLAY_LAB); fi
    if [[ ${PADDED_DRAG_LAB:-0} == 1 ]]; then flags+=(-D PADDED_DRAG_LAB); fi
    ;;
  '') ;;
  *) exit 2 ;;
esac
xcrun clang -O2 -DPADDED_VM_CHECK -I"$bridge/include" -I"$lib/build/include" -I"$lib/source/include" \
  -c "$bridge/bridge.c" -o "$work/vm-bridge.o"
xcrun swiftc -parse-as-library -O -lbsm -D PADDED_LIVE_INPUT_CHECK ${flags[@]+"${flags[@]}"} \
  -import-objc-header "$bridge/include/CVNCBridge.h" Padded/*.swift Tests/PaddedVM/SessionCheck.swift \
  "$work/vm-bridge.o" "$work/clipboard-files.o" -o "$work/SessionCheck"
