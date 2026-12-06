#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
root=$PWD
work="$root/.build/padded"
identity="${PADDED_CODESIGN_IDENTITY:-Padded Local VNC Development}"
release=false
swift_target=()
if [[ $# -eq 2 && $1 == --release && $2 =~ ^[0-9a-f]{40}$ ]]; then
  release=true
  source_commit="$2"
  work="$root/.build/padded-release"
  if [[ "$(uname -m)" != arm64 || "$(git rev-parse HEAD)" != "$source_commit" ]]; then
    echo "Release builds require Apple Silicon and a checkout of the specified commit." >&2
    exit 1
  fi
  swift_target=(-target arm64-apple-macos26.0)
  export MACOSX_DEPLOYMENT_TARGET=26.0
elif [[ $# -gt 1 || ( $# -eq 1 && "$1" != "--run" ) ]]; then
  echo "Usage: bash scripts/build-padded.sh [--run | --release COMMIT_SHA]" >&2
  exit 2
fi
keychain=()
sign_keychain=()
if [[ -n "${PADDED_CODESIGN_KEYCHAIN:-}" ]]; then
  keychain=("$PADDED_CODESIGN_KEYCHAIN")
  sign_keychain=(--keychain "$PADDED_CODESIGN_KEYCHAIN")
fi
fingerprint="$(security find-identity -p codesigning ${keychain[@]+"${keychain[@]}"} | awk -F '"' -v identity="$identity" '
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
patch -d "$source" -p1 < "$root/Padded/session-diagnostics.patch"
cat "$root/Padded/session-info.patch" >> "$source/patches/libvncclient-virtual-session.patch"
cat "$root/Padded/session-cancellation.patch" >> "$source/patches/libvncclient-virtual-session.patch"
bash "$source/scripts/build-session-library.sh"
app="$work/Padded.app"
staging="$(mktemp -d "$work/staging.XXXXXX")"
trap 'rm -rf "$staging"' EXIT
candidate="$staging/Padded.app"
contents="$candidate/Contents"
mkdir -p "$contents"/{MacOS,Frameworks}
cp "$source"/.build/session-libs/*.dylib "$contents/Frameworks/"
cp "$root/Padded/Info.plist" "$contents/"
if "$release"; then
  /usr/libexec/PlistBuddy -c "Add :PaddedSourceCommit string $source_commit" "$contents/Info.plist"
  /usr/libexec/PlistBuddy -c 'Add :LSMinimumSystemVersion string 26.0' "$contents/Info.plist"
fi
bridge="$source/Sources/CVNCBridge"
cat "$root/Padded/WindowDisplay.c" "$root/Padded/ConnectionCancellation.c" >> "$bridge/bridge.c"
echo 'int padded_resize_display(TMVNC *, int, int, int, int);' >> "$bridge/include/CVNCBridge.h"
echo 'int padded_vnc_connect(TMVNC *, int (*)(int, void *), void *);' >> "$bridge/include/CVNCBridge.h"
lib="$source/.build/session-library"
xcrun clang -O2 -I"$bridge/include" -I"$lib/build/include" -I"$lib/source/include" \
  -c "$bridge/bridge.c" -o "$work/bridge.o"
xcrun swiftc -parse-as-library -O ${swift_target[@]+"${swift_target[@]}"} -import-objc-header "$bridge/include/CVNCBridge.h" \
  "$root"/Padded/*.swift "$work/bridge.o" -o "$contents/MacOS/Padded"
bundle_id="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$contents/Info.plist")"
sign=(codesign --force --sign "$fingerprint" ${sign_keychain[@]+"${sign_keychain[@]}"})
requirement="identifier \"$bundle_id\" and certificate leaf = H\"$fingerprint\""
if "$release"; then
  sign+=(--timestamp=none)
  for binary in "$contents/MacOS/Padded" "$contents"/Frameworks/*.dylib; do
    [[ "$(xcrun lipo -archs "$binary")" == arm64 ]]
  done
  for library in "$contents"/Frameworks/*.dylib; do
    "${sign[@]}" "$library"
  done
fi
"${sign[@]}" --requirements "=designated => $requirement" "$candidate"
codesign --verify --deep --strict "$candidate"
codesign --verify --test-requirement "=$requirement" "$candidate"
if "$release"; then
  # A release stages a fresh bundle and never starts or stops a local session.
  rm -rf "$app"
else
  # Do not replace the executable of a running client.
  xcrun swift "$root/scripts/stop-padded.swift" "$app"
fi
ditto "$candidate" "$app"
codesign --verify --deep --strict "$app"
if [[ "${1:-}" == "--run" ]]; then open "$app"; fi
echo "$app"
