#!/bin/bash
# Verify upgrade access using a synthetic item and a separate signing identifier.
set -euo pipefail
cd "$(dirname "$0")/.."
identity="${1:?Pass the signing certificate SHA-1 fingerprint}"
[[ "$identity" =~ ^[[:xdigit:]]{40}$ ]]
work="$(mktemp -d "${TMPDIR%/}/padded-keychain-check.XXXXXX")"
account="$(uuidgen)"
service="org.padded.localvnc.signed.127.0.0.1:5900"
cleanup() {
  security delete-generic-password -s "$service" -a "$account" >/dev/null 2>&1 || true
  rm -rf "$work"
}
trap cleanup EXIT
cat > "$work/main.swift" <<'SWIFT'
import Foundation
let account = CommandLine.arguments[1]
do {
#if OLD_BUILD
    try LoginStore.save("synthetic-check", for: account)
#else
    guard try LoginStore.load(account) == "synthetic-check" else { exit(1) }
#endif
} catch {
    fputs("Silent Keychain check failed: \(error)\n", stderr)
    exit(1)
}
SWIFT
id=org.padded.localvnc.keychain-check
for build in OLD_BUILD NEW_BUILD; do
  xcrun swiftc -D "$build" LocalVNC/LoginStore.swift "$work/main.swift" -o "$work/check"
  codesign -f -i "$id" -s "$identity" -r "=designated => identifier \"$id\" and certificate leaf = H\"$identity\"" "$work/check"
  "$work/check" "$account"
done
echo "Both signed builds accessed the synthetic item without Keychain UI."
