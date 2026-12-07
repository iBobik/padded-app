#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
root=$PWD
source scripts/padded-source-archives.sh
commit=$1
output=$2
build=.build/padded-release
[[ "$commit" =~ ^[0-9a-f]{40}$ && "$(git rev-parse HEAD)" == "$commit" ]]

verify_source_archive "$build/agent-desktop.tar.gz" "$agent_sha"
verify_source_archive "$build/libvncserver.tar.gz" "$vnc_sha"
verify_source_archive "$build/openssl-$openssl_version.tar.gz" "$openssl_sha"

stage="$(mktemp -d "${TMPDIR:-/tmp}/padded-source.XXXXXX")"
trap 'rm -rf "$stage"' EXIT
name="Padded-$commit"
mkdir -p "$stage/$name"
git archive "$commit" | tar -xf - -C "$stage/$name"
dependencies="$stage/$name/dependencies"
mkdir "$dependencies"
cp "$build/agent-desktop.tar.gz" "$build/libvncserver.tar.gz" \
   "$build/openssl-$openssl_version.tar.gz" "$dependencies/"
(
  cd "$dependencies"
  shasum -a 256 agent-desktop.tar.gz libvncserver.tar.gz "openssl-$openssl_version.tar.gz" > SHA256SUMS
)
mkdir -p "$(dirname "$output")"
tar -czf "$stage/source.tar.gz" -C "$stage" "$name"
mv "$stage/source.tar.gz" "$output"
