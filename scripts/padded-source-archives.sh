#!/bin/bash
# Shared by the build and corresponding-source packager.
agent_revision=52d5f3f4779ecbfb18407dbe7fd0715dc88dc2b1

decoder_fingerprint() {
  (
    cd "$1"
    shasum -a 256 Padded/Display{Limits,Selection}.h Padded/session-*.patch \
      Padded/ScreenSharingAuth.c scripts/{build-padded,build-padded-libraries,padded-source-archives}.sh
  )
}
vnc_revision=9b54b1ec32731bd23158ca014dc18014db4194c3
openssl_version=4.1.1
agent_sha=54eafc6c9729cc350d71cf707e2c482cd4ee446c60bc19bb910e9569f12800b6
vnc_sha=662c311e0d4a8fc71bae6cf4759308948e4681c2e23987583ff2121cb1f1aedf
openssl_sha=cb6a1080edd2f71fd0cf785d57df479fe67998aa166151f407cb50e50db8fc62

verify_source_archive() {
  local archive=$1 checksum=$2
  if ! printf '%s  %s\n' "$checksum" "$archive" | shasum -a 256 --check --status; then
    echo "Source checksum failed: $archive" >&2
    return 1
  fi
}

fetch_source_archive() {
  local archive=$1 checksum=$2 url=$3 supplied="$root/dependencies/${1##*/}"
  if [[ ! -f "$archive" ]]; then
    if [[ -f "$supplied" ]]; then
      cp "$supplied" "$archive.download"
    else
      curl -fsSL --retry 3 "$url" -o "$archive.download"
    fi
    verify_source_archive "$archive.download" "$checksum"
    mv "$archive.download" "$archive"
  else
    verify_source_archive "$archive" "$checksum"
  fi
}
