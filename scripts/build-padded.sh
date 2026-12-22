#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
root=$PWD
work="$root/.build/padded"
identity="${PADDED_CODESIGN_IDENTITY:-Padded Local VNC Development}"
release=false
adhoc=false
test_run=false
swift_target=()
if [[ $# -eq 2 && $1 == --release && $2 =~ ^[0-9a-f]{40}$ ]]; then
  release=true
  adhoc=true
  source_commit="$2"
  work="$root/.build/padded-release"
  if [[ "$(uname -m)" != arm64 || "$(git rev-parse HEAD)" != "$source_commit" ]]; then
    echo "Release builds require Apple Silicon and a checkout of the specified commit." >&2
    exit 1
  fi
  if ! git diff --quiet "$source_commit" -- ||
     [[ -n "$(git ls-files --others --exclude-standard -- Padded scripts LICENSE THIRD_PARTY_NOTICES.md)" ]]; then
    echo "Release build inputs must match the source commit." >&2
    exit 1
  fi
  swift_target=(-target arm64-apple-macos26.0)
  export MACOSX_DEPLOYMENT_TARGET=26.0
elif [[ $# -eq 1 && $1 == --adhoc ]]; then
  adhoc=true
  work="$root/.build/padded-adhoc"
  if [[ ${PADDED_CODEMAGIC_BUILD:-} == 1 ]]; then
    swift_target=(-target arm64-apple-macos27.0)
  fi
elif [[ $# -ge 1 && $1 == --test-run && ( $# -eq 1 || ( $# -eq 2 && $2 == --prompt-password ) ) ]]; then
  adhoc=true
  test_run=true
  work="$root/.build/padded-adhoc"
  swift_target=(-D PADDED_TEST_PLAINTEXT -D PADDED_TEST_APP)
elif [[ $# -gt 1 || ( $# -eq 1 && "$1" != "--run" ) ]]; then
  echo "Usage: bash scripts/build-padded.sh [--run | --adhoc | --test-run [--prompt-password] | --release COMMIT_SHA]" >&2
  exit 2
fi
fingerprint=-
if ! "$adhoc"; then
  fingerprint="$(security find-identity -p codesigning | awk -F '"' -v identity="$identity" '
  /^  Valid identities only/ { exit }
  $2 == identity || index($1, identity " ") { split($1, parts, /[[:space:]]+/); print parts[3] }
')"
  if ! [[ "$fingerprint" =~ ^[[:xdigit:]]{40}$ ]]; then
    echo "A unique code-signing identity is required: $identity" >&2
    exit 1
  fi
fi
source "$root/scripts/padded-source-archives.sh"
archive="$work/agent-desktop.tar.gz"
source="$work/agent-desktop-$agent_revision"
mkdir -p "$work"
fetch_source_archive "$archive" "$agent_sha" \
  "https://codeload.github.com/kyle-meinhardt/agent-desktop/tar.gz/$agent_revision"
tar -xzf "$archive" -C "$work"
patch -d "$source" -p1 < "$root/Padded/session-diagnostics.patch"
cat "$root/Padded/session-info.patch" >> "$source/patches/libvncclient-virtual-session.patch"
cat "$root/Padded/session-rsa-srp.patch" >> "$source/patches/libvncclient-virtual-session.patch"
append_decoder_source() {
  printf '%s\n' '--- /dev/null' "+++ b/src/libvncclient/$2"
  printf '@@ -0,0 +1,%s @@\n' "$(wc -l < "$root/Padded/$1" | tr -d ' ')"
  sed 's/^/+/' "$root/Padded/$1"
}
{
  append_decoder_source DisplayLimits.h DisplayLimits.h
  append_decoder_source DisplaySelection.h padded_display_selection.h
  append_decoder_source ScreenSharingAuth.c padded_screen_sharing_auth.inc
} >> "$source/patches/libvncclient-virtual-session.patch"
bash "$root/scripts/build-padded-libraries.sh" "$work" "$source"
decoder_fingerprint "$root" > "$source/.build/session-library/decoder-inputs"
app="$work/Padded.app"
if "$test_run"; then app="$work/Padded Test.app"; fi
staging="$(mktemp -d "$work/staging.XXXXXX")"
trap 'rm -rf "$staging"' EXIT
candidate="$staging/Padded.app"
contents="$candidate/Contents"
licenses="$contents/Resources/Licenses"
mkdir -p "$contents"/{MacOS,Frameworks} "$licenses"
cp "$source/.build/session-libs/libvncclient-session.dylib" "$contents/Frameworks/"
cp "$root/LICENSE" "$root/THIRD_PARTY_NOTICES.md" "$licenses/"
cp "$source/THIRD_PARTY_NOTICES.md" "$licenses/Agent-Desktop-Notices.md"
cp "$source/licenses/TerminalMac-MIT.txt" "$licenses/"
cp "$source/.build/session-library/source/COPYING" "$licenses/LibVNCServer-COPYING.txt"
tar -xOf "$work/openssl-$openssl_version.tar.gz" "openssl-$openssl_version/LICENSE.txt" > "$licenses/OpenSSL-LICENSE.txt"
cp "$root/Padded/Info.plist" "$contents/"
if ! "$test_run"; then
  mkdir -p "$contents/Library/LaunchAgents"
  cp "$root/Padded/cz.poboril.padded.domain.plist" "$contents/Library/LaunchAgents/"
fi
if "$test_run"; then
  /usr/libexec/PlistBuddy -c 'Set :CFBundleIdentifier cz.poboril.padded.test' \
    -c 'Set :CFBundleName Padded Test' "$contents/Info.plist"
fi
if "$release"; then
  /usr/libexec/PlistBuddy -c "Add :PaddedSourceCommit string $source_commit" "$contents/Info.plist"
  /usr/libexec/PlistBuddy -c 'Add :LSMinimumSystemVersion string 26.0' "$contents/Info.plist"
fi
bridge="$source/Sources/CVNCBridge"
cat "$root/Padded/DisplayLimits.h" "$bridge/bridge.c" > "$bridge/combined.c"
mv "$bridge/combined.c" "$bridge/bridge.c"
if "$test_run" && [[ ${PADDED_TEST_RAW:-0} == 1 ]]; then
  echo '#define PADDED_TEST_RAW 1' >> "$bridge/bridge.c"
fi
cat "$root/Padded/WindowDisplay.c" "$root/Padded/ScreenSharingBridge.c" >> "$bridge/bridge.c"
cat "$root/Padded/ClipboardFiles.h" >> "$bridge/include/CVNCBridge.h"
echo 'int padded_resize_display(TMVNC *, int, int, int, int);' >> "$bridge/include/CVNCBridge.h"
cat >> "$bridge/include/CVNCBridge.h" <<'EOF'
int padded_vnc_read_host_key(TMVNC *, uint8_t *, int (*)(int, void *), void *);
int padded_vnc_authenticate(TMVNC *, const uint8_t *, const char *, const char *, int);
int padded_vnc_finish(TMVNC *, int, int);
uint32_t padded_vnc_last_message(TMVNC *);
uint32_t padded_vnc_last_encoding(TMVNC *);
int padded_vnc_backlog(TMVNC *);
int padded_vnc_display_count(TMVNC *);
int padded_lab_three_displays(TMVNC *);
int padded_vnc_display_pending(TMVNC *);
uint32_t padded_vnc_selected_display(TMVNC *);
uint32_t padded_vnc_display_points(TMVNC *);
int padded_vnc_refresh_after_pause(TMVNC *);
unsigned int padded_vnc_received_pixels(TMVNC *);
int padded_vnc_display_matches(TMVNC *, int, int, int, int);
EOF
lib="$source/.build/session-library"
xcrun clang -O2 -I"$bridge/include" -I"$lib/build/include" -I"$lib/source/include" \
  -c "$bridge/bridge.c" -o "$work/bridge.o"
xcrun clang -O2 -c "$root/Padded/ClipboardFiles.c" -o "$work/clipboard-files.o"
xcrun swiftc -parse-as-library -O ${swift_target[@]+"${swift_target[@]}"} -import-objc-header "$bridge/include/CVNCBridge.h" \
  "$root"/Padded/*.swift "$work/bridge.o" "$work/clipboard-files.o" -lbsm -o "$contents/MacOS/Padded"
bundle_id="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$contents/Info.plist")"
sign=(codesign --force --sign "$fingerprint")
requirement="identifier \"$bundle_id\" and certificate leaf = H\"$fingerprint\""
if "$release"; then
  for binary in "$contents/MacOS/Padded" "$contents"/Frameworks/*.dylib; do
    [[ "$(xcrun lipo -archs "$binary")" == arm64 ]]
  done
fi
if "$adhoc"; then
  "${sign[@]}" "$candidate"
else
  "${sign[@]}" --requirements "=designated => $requirement" "$candidate"
  codesign --verify --test-requirement "=$requirement" "$candidate"
fi
codesign --verify --deep --strict "$candidate"
if "$test_run" || { ! "$release" && ! "$adhoc"; }; then
  # Do not replace the executable of a running client.
  xcrun swift "$root/scripts/stop-padded.swift" "$app"
else
  rm -rf "$app"
fi
ditto "$candidate" "$app"
codesign --verify --deep --strict "$app"
if [[ "${1:-}" == "--run" ]]; then open "$app"; fi
echo "$app"
if "$test_run"; then
  if [[ ${2:-} == --prompt-password ]]; then
    open "$app" --args --prompt-password
  else
    exec "$app/Contents/MacOS/Padded"
  fi
fi
