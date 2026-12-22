#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

work="$(mktemp -d "${TMPDIR:-/tmp}/padded-offline.XXXXXX")"
trap 'rm -rf "$work"' EXIT

xcrun swiftc -parse-as-library Padded/WindowResolution.swift Padded/DisplayStartupQueue.swift Padded/DisplayNegotiation.swift \
  Tests/PaddedResolution/ResolutionChecks.swift -o "$work/resolution"
"$work/resolution"
xcrun swiftc -parse-as-library Padded/SessionLog.swift Tests/PaddedResolution/SessionLogChecks.swift -o "$work/session-log"
"$work/session-log"
xcrun clang -Wall -Wextra -Werror Tests/PaddedResolution/DisplaySelection.c -o "$work/display-selection"
"$work/display-selection"
source scripts/padded-source-archives.sh
lib="${1:-.build/padded-adhoc}/agent-desktop-$agent_revision/.build/session-library"
if [[ ! -f "$lib/build/libvncclient.dylib" ]] || ! decoder_fingerprint . | cmp -s - "$lib/decoder-inputs"; then
  echo "Missing or stale decoder. Run bash scripts/build-padded.sh --adhoc first." >&2
  exit 1
fi
xcrun clang -I"$lib/build/include" -I"$lib/source/include" Tests/PaddedResolution/DisplayStream.c \
  -L"$lib/build" -lvncclient -Wl,-rpath,"$PWD/$lib/build" -o "$work/display-stream"
"$work/display-stream"

xcrun swiftc Padded/DesktopSurface.swift Padded/DesktopPreview.swift Padded/DomainBadge.swift \
  Padded/DomainAccount.swift Padded/AccountJournal.swift Tests/PaddedSurface/main.swift -o "$work/surface"
"$work/surface"

xcrun swiftc -parse-as-library Padded/ScreenSharingTrust.swift \
  Tests/PaddedScreenSharing/TrustChecks.swift -o "$work/screen-sharing-trust"
"$work/screen-sharing-trust"

xcrun swiftc -parse-as-library Padded/ConsoleSession.swift \
  Tests/PaddedScreenSharing/ConsoleChecks.swift -o "$work/console-check"
"$work/console-check"

xcrun swiftc -parse-as-library Padded/DomainConfirmation.swift \
  Tests/PaddedCredentials/ConfirmationChecks.swift -o "$work/confirmation"
"$work/confirmation"

xcrun clang -Wall -Wextra -Werror -c Padded/ClipboardFiles.c -o "$work/files.o"
xcrun swiftc -parse-as-library -lbsm -import-objc-header Padded/ClipboardFiles.h "$work/files.o" \
  Padded/Clipboard*.swift Padded/ConsoleSession.swift Padded/DomainAccount.swift Padded/AgentLaunch.swift Padded/DomainAgent.swift Padded/DomainAudio.swift \
  Tests/PaddedDomainAgent/ClipboardChecks.swift -o "$work/clipboard"
"$work/clipboard"
