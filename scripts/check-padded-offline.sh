#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

work="$(mktemp -d "${TMPDIR:-/tmp}/padded-offline.XXXXXX")"
trap 'rm -rf "$work"' EXIT

xcrun swiftc -parse-as-library Padded/WindowResolution.swift \
  Tests/PaddedResolution/ResolutionChecks.swift -o "$work/resolution"
"$work/resolution"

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
