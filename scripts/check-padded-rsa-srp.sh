#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/padded-source-archives.sh
build="${1:-.build/padded}"
agent="$PWD/$build/agent-desktop-$agent_revision"
lib="$agent/.build/session-library"
runtime="$agent/.build/session-libs"
work="$(mktemp -d "${TMPDIR:-/tmp}/padded-rsa-check.XXXXXX")"
trap 'rm -rf "$work"' EXIT

xcrun clang -I"$lib/build/include" -I"$lib/source/include" Tests/PaddedScreenSharing/AuthClient.c \
  "$runtime/libvncclient-session.dylib" -Wl,-rpath,"$runtime" -o "$work/AuthClient"
python3 Tests/PaddedScreenSharing/check-auth.py "$work/AuthClient" /usr/bin/openssl
