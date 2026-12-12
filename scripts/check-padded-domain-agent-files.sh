#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

if [[ $# -eq 2 && $1 == --account && $2 == test ]]; then
  # The host owns the rendezvous directory. Only test gets traversal access;
  # the source remains under a private subdirectory.
  work="$(mktemp -d /Users/Shared/padded-clone.XXXXXX)"
  sender=
  cleanup() {
    if [[ -n $sender ]]; then
      kill "$sender" 2>/dev/null || true
      wait "$sender" 2>/dev/null || true
    fi
    rm -rf "$work"
  }
  trap cleanup EXIT
  mkdir -m 700 "$work/source"
  chmod +a 'user:test allow search' "$work"
  xcrun clang -Wall -Wextra -Werror Tests/PaddedDomainAgent/FileTransferCheck.c \
    -framework Security -framework CoreFoundation -lbsm -o "$work/check"
  codesign --force --sign - "$work/check"
  challenge="$(uuidgen | cut -c1-8)"
  (
    cd "$work/source"
    exec "$work/check" send-grant "$work/ipc" "$(id -u test)" "$challenge"
  ) &
  sender=$!
  for ((attempt = 0; attempt < 30; attempt++)); do
    [[ ! -S "$work/ipc" ]] || break
    sleep 0.1
  done
  [[ -S "$work/ipc" ]]
  bash scripts/check-padded-input.sh --account test clone "$work" "$(id -u)" "$challenge"
  wait "$sender"
  sender=
  exit
fi

# Optional first argument: a writable directory on the APFS volume to test.
volume_dir="$(cd "${1:-${TMPDIR:-/tmp}}" && pwd -P)"
work="$(mktemp -d "$volume_dir/padded-domain-agent.XXXXXX")"
trap 'rm -rf "$work"' EXIT

xcrun clang -Wall -Wextra -Werror Tests/PaddedDomainAgent/FileTransferCheck.c \
  -framework Security -framework CoreFoundation -lbsm -o "$work/check"
cd "$work"
./check
