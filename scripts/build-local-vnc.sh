#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
root=$PWD
work="$root/.build/local-vnc"
identity="${PADDED_CODESIGN_IDENTITY:-Padded Local VNC Development}"
if [[ $# -gt 1 || ( $# -eq 1 && "$1" != "--run" ) ]]; then
  echo "Usage: bash scripts/build-local-vnc.sh [--run]" >&2
  exit 2
fi
fingerprint="$(security find-identity -p codesigning | awk -F '"' -v identity="$identity" '
  /^  Valid identities only/ { exit }
  $2 == identity || index($1, identity " ") { split($1, parts, /[[:space:]]+/); print parts[3] }
')"
if ! [[ "$fingerprint" =~ ^[[:xdigit:]]{40}$ ]]; then
  echo "A unique code-signing identity is required: $identity" >&2
  exit 1
fi
revision=52d5f3f4779ecbfb18407dbe7fd0715dc88dc2b1
archive="$work/agent-desktop.tar.gz"
source="$work/agent-desktop-$revision"
mkdir -p "$work"
if [[ ! -f "$archive" ]]; then
  curl -fsSL "https://codeload.github.com/kyle-meinhardt/agent-desktop/tar.gz/$revision" -o "$archive.download"
  mv "$archive.download" "$archive"
fi
echo "54eafc6c9729cc350d71cf707e2c482cd4ee446c60bc19bb910e9569f12800b6  $archive" | shasum -a 256 --check --status
tar -xzf "$archive" -C "$work"
patch -d "$source" -p1 < "$root/LocalVNC/session-diagnostics.patch"
cat "$root/LocalVNC/session-info.patch" >> "$source/patches/libvncclient-virtual-session.patch"
bash "$source/scripts/build-session-library.sh"
app="$work/Padded Local VNC.app"
staging="$(mktemp -d "$work/staging.XXXXXX")"
trap 'rm -rf "$staging"' EXIT
candidate="$staging/Padded Local VNC.app"
contents="$candidate/Contents"
mkdir -p "$contents"/{MacOS,Frameworks}
cp "$source"/.build/session-libs/*.dylib "$contents/Frameworks/"
cp "$root/LocalVNC/Info.plist" "$contents/"
bridge="$source/Sources/CVNCBridge"
cat "$root/LocalVNC/WindowDisplay.c" >> "$bridge/bridge.c"
echo 'int padded_resize_display(TMVNC *, int, int, int, int);' >> "$bridge/include/CVNCBridge.h"
lib="$source/.build/session-library"
xcrun clang -O2 -I"$bridge/include" -I"$lib/build/include" -I"$lib/source/include" \
  -c "$bridge/bridge.c" -o "$work/bridge.o"
xcrun swiftc -D PADDED_TEST_PLAINTEXT -parse-as-library -O -import-objc-header "$bridge/include/CVNCBridge.h" \
  "$root"/LocalVNC/*.swift "$work/bridge.o" -o "$contents/MacOS/LocalVNC"
requirement="identifier \"org.padded.localvnc\" and certificate leaf = H\"$fingerprint\""
codesign --force --sign "$fingerprint" --requirements "=designated => $requirement" "$candidate"
codesign --verify --deep --strict "$candidate"
codesign --verify --test-requirement "=$requirement" "$candidate"
# Close every running copy from this build path, including older builds with
# the same bundle ID. Do not replace the executable of a running client.
xcrun swift "$root/scripts/stop-local-vnc.swift" "$app"
ditto "$candidate" "$app"
codesign --verify --deep --strict "$app"
if [[ "${1:-}" == "--run" ]]; then open "$app"; fi
echo "$app"
