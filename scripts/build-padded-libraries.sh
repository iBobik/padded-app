#!/bin/bash
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
source "$root/scripts/padded-source-archives.sh"
work=$1
agent=$2
command -v cmake >/dev/null || { echo 'Install CMake (brew install cmake).' >&2; exit 1; }

openssl_archive="$work/openssl-$openssl_version.tar.gz"
fetch_source_archive "$openssl_archive" "$openssl_sha" \
  "https://github.com/openssl/openssl/releases/download/openssl-$openssl_version/openssl-$openssl_version.tar.gz"
openssl="$work/openssl-$openssl_version-static"
if [[ ! -f "$openssl/.complete" ]]; then
  temporary="$(mktemp -d "$work/openssl-build.XXXXXX")"
  trap 'rm -rf "$temporary"' EXIT
  tar -xzf "$openssl_archive" -C "$temporary"
  (
    cd "$temporary/openssl-$openssl_version"
    export CC="$(xcrun --find clang)" MACOSX_DEPLOYMENT_TARGET=26.0
    export SDKROOT="$(xcrun --sdk macosx --show-sdk-path)"
    ./Configure "darwin64-$(uname -m)-cc" no-shared no-module no-tests no-apps \
      --prefix="$openssl" --libdir=lib
    make -s -j 8 build_sw
    make -s install_sw DESTDIR="$temporary/install"
  )
  touch "$temporary/install$openssl/.complete"
  mv "$temporary/install$openssl" "$openssl"
fi
echo "Using pinned OpenSSL $openssl_version (static)"

vnc_archive="$work/libvncserver.tar.gz"
fetch_source_archive "$vnc_archive" "$vnc_sha" "https://codeload.github.com/LibVNC/libvncserver/tar.gz/$vnc_revision"
base="$agent/.build/session-library"
output="$agent/.build/session-libs"
patch_file="$agent/patches/libvncclient-virtual-session.patch"
mkdir -p "$base" "$output"
patch_hash="$(shasum -a 256 "$patch_file" | cut -d ' ' -f 1)"
if [[ ! -f "$base/patch-hash" ]] || [[ "$(cat "$base/patch-hash")" != "$patch_hash" ]]; then
  rm -rf "$base/source" "$base/build"
  mkdir "$base/source"
  tar -xzf "$vnc_archive" -C "$base/source" --strip-components=1
  patch --directory "$base/source" -p1 < "$patch_file"
  echo "$patch_hash" > "$base/patch-hash"
fi

cmake -S "$base/source" -B "$base/build" -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_OSX_DEPLOYMENT_TARGET=26.0 -DCMAKE_POLICY_VERSION_MINIMUM=3.5 \
  -DOPENSSL_ROOT_DIR="$openssl" -DOPENSSL_INCLUDE_DIR="$openssl/include" \
  -DOPENSSL_SSL_LIBRARY="$openssl/lib/libssl.a" -DOPENSSL_CRYPTO_LIBRARY="$openssl/lib/libcrypto.a" \
  -DOPENSSL_USE_STATIC_LIBS=ON -DWITH_OPENSSL=ON -DWITH_GNUTLS=OFF -DWITH_GCRYPT=OFF \
  -DWITH_JPEG=OFF -DWITH_PNG=OFF -DWITH_LZO=OFF -DWITH_SASL=OFF \
  -DWITH_EXAMPLES=OFF -DWITH_TESTS=OFF -DWITH_SDL=OFF -DWITH_GTK=OFF -DWITH_QT=OFF \
  -DWITH_LIBSSHTUNNEL=OFF -DWITH_FFMPEG=OFF -DWITH_WEBSOCKETS=OFF -DWITH_XCB=OFF \
  -DWITH_TIGHTVNC_FILETRANSFER=OFF -DWITH_SYSTEMD=OFF -DBUILD_SHARED_LIBS=ON
cmake --build "$base/build" --target vncclient --parallel 4
library="$output/libvncclient-session.dylib"
cp "$base/build/libvncclient.0.9.15.dylib" "$library"
xcrun install_name_tool -id @rpath/libvncclient-session.dylib "$library"
if ! xcrun otool -L "$library" | awk 'NR > 2 && $1 !~ /^\/(usr\/lib|System\/Library)\// { print; bad=1 } END { exit bad }'; then
  echo 'The session library depends on a non-system dynamic library.' >&2
  exit 1
fi
codesign --force --sign - "$library"
