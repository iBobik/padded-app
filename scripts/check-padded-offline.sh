#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

work="$(mktemp -d "${TMPDIR:-/tmp}/padded-offline.XXXXXX")"
trap 'rm -rf "$work"' EXIT

xcrun swiftc -parse-as-library Padded/WindowResolution.swift \
  Tests/PaddedResolution/ResolutionChecks.swift -o "$work/resolution"
"$work/resolution"

xcrun swiftc Padded/DesktopSurface.swift Tests/PaddedSurface/main.swift -o "$work/surface"
"$work/surface"

xcrun swiftc -parse-as-library Padded/ScreenSharingTrust.swift \
  Tests/PaddedScreenSharing/TrustChecks.swift -o "$work/screen-sharing-trust"
"$work/screen-sharing-trust"

xcrun swiftc -parse-as-library Padded/ConsoleSession.swift \
  Tests/PaddedScreenSharing/ConsoleChecks.swift -o "$work/console-check"
"$work/console-check"

xcrun swiftc -parse-as-library Padded/ClipboardPayload.swift \
  Tests/PaddedDomainAgent/ClipboardChecks.swift -o "$work/clipboard"
"$work/clipboard"
