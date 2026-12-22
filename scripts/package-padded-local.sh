#!/bin/bash
# Build a local copy accessible from both GUI accounts after installation.
set -euo pipefail
cd "$(dirname "$0")/.."
bash scripts/build-padded.sh --adhoc
work="$PWD/.build/padded-adhoc"
stage="$(mktemp -d "$work/disk.XXXXXX")"
trap 'rm -rf "$stage"' EXIT
mkdir "$stage/root"
ditto "$work/Padded.app" "$stage/root/Padded Lab.app"
codesign --verify --deep --strict "$stage/root/Padded Lab.app"
ln -s /Applications "$stage/root/Applications"
hdiutil create -quiet -volname "Padded Lab" -format UDZO -srcfolder "$stage/root" "$stage/Padded-Lab.dmg"
hdiutil verify -quiet "$stage/Padded-Lab.dmg"
mv "$stage/Padded-Lab.dmg" "$work/Padded-Lab.dmg"
echo "$work/Padded-Lab.dmg"
