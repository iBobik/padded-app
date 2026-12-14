#!/bin/bash
# Verify Secure Enclave storage across signed builds using a temporary vault.
set -euo pipefail
cd "$(dirname "$0")/.."
identity="${1:?Pass the signing certificate SHA-1 fingerprint (or - for mock)}"
mode="${2:-open}"
if [[ $# -gt 2 || ( "$mode" != open && "$mode" != cancel && "$mode" != mock ) ]]; then
  echo "Usage: $0 SIGNING_FINGERPRINT [open|cancel|mock] | $0 - mock" >&2
  exit 2
fi
[[ "$identity" =~ ^[[:xdigit:]]{40}$ || ( "$identity" == - && "$mode" == mock ) ]]
key_source=Padded/CredentialKey.swift
if [[ "$mode" == mock ]]; then
  key_source=Tests/PaddedCredentials/MockCredentialKey.swift
fi
work="$(mktemp -d "${TMPDIR%/}/padded-keychain-check.XXXXXX")"
trap 'rm -rf "$work"' EXIT
cat > "$work/main.swift" <<'SWIFT'
import CryptoKit
import Foundation
import LocalAuthentication

@main
struct Check {
    static func main() async throws {
        let account = "synthetic-account"
        let password = "synthetic-check"
        let vault = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
        let mode = CommandLine.arguments[2]
        #if OLD_BUILD
        guard try await LoginStore.load(account, directory: vault) == nil else { exit(1) }
        let available = mode == "mock" || (SecureEnclave.isAvailable
            && LAContext().canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil))
        do {
            try LoginStore.save(password, for: account, directory: vault)
        } catch {
            guard !available, !FileManager.default.fileExists(atPath: vault.path) else { throw error }
            print("PASS: saving without available Touch ID failed and created no vault.")
            exit(77)
        }
        guard available else { exit(1) }
        print("PASS: first build saved the synthetic credential.")
        if mode == "mock" {
            let stage = vault.appending(path: "pending")
            let destination = vault.appending(path: "final")
            try LoginStore.save(password, for: account, directory: stage)
            guard try LoginStore.promote(account, from: stage, to: destination),
                  try LoginStore.promote(account, from: stage, to: destination) else { exit(1) }
            try LoginStore.save("other-synthetic", for: account, directory: stage)
            do {
                _ = try LoginStore.promote(account, from: stage, to: destination)
                exit(1)
            } catch {}
            try LoginStore.remove(account, directory: stage)
            guard try LoginStore.hasRecord(account, directory: destination),
                  try !LoginStore.hasRecord(account, directory: stage) else { exit(1) }
            print("PASS: idempotent credential promotion, collision refusal and independent staging cleanup.")
        }
        #else
        if mode == "mock", let state = ProcessInfo.processInfo.environment["PADDED_MOCK_TOUCH_ID"],
           state == "cancelled" || state == "locked" {
            do {
                _ = try await LoginStore.load(account, directory: vault)
            } catch {
                print("PASS (mock): \(state) did not return the password.")
                return
            }
            fputs("FAIL (mock): \(state) did not deny access.\n", stderr)
            exit(1)
        }
        do {
            _ = try await LoginStore.load(account, directory: vault, allowInteraction: false)
            fputs("FAIL: the second build did not require interaction.\n", stderr)
            exit(1)
        } catch {
            print("PASS: noninteractive read denied.")
        }
        if mode == "cancel" {
            print("Cancel the Touch ID prompt.")
            do {
                _ = try await LoginStore.load(account, directory: vault)
                fputs("FAIL: the second build returned a password after cancellation was requested.\n", stderr)
                exit(1)
            } catch {
                print("PASS: cancelled unlock did not return the password.")
            }
        }
        if mode != "mock" { print("Approve the Touch ID prompt to verify access after the update.") }
        guard try await LoginStore.load(account, directory: vault) == password else { exit(1) }
        print(mode == "mock" ? "PASS (mock): second build opened the credential after approval."
                             : "PASS: second build opened the credential with Touch ID.")
        try LoginStore.remove(account, directory: vault)
        guard try await LoginStore.load(account, directory: vault) == nil else { exit(1) }
        print("PASS: removal deleted the credential.")
        #endif
    }
}
SWIFT
id=cz.poboril.padded.encrypted-credentials-check
sign=(codesign -f -i "$id" -s "$identity")
verify=(codesign --verify --strict)
if [[ "$identity" != - ]]; then
  requirement="identifier \"$id\" and certificate leaf = H\"$identity\""
  sign+=(-r "=designated => $requirement")
  verify+=(--test-requirement "=$requirement")
fi
for build in OLD_BUILD NEW_BUILD; do
  candidate="$work/$build"
  xcrun swiftc -parse-as-library -D "$build" Padded/LoginStore.swift "$key_source" "$work/main.swift" -o "$candidate"
  "${sign[@]}" "$candidate"
  "${verify[@]}" "$candidate"
done
for build in OLD_BUILD NEW_BUILD; do
  mv -f "$work/$build" "$work/check"
  if [[ "$mode" == mock && "$build" == NEW_BUILD ]]; then
    for state in cancelled locked approved; do
      PADDED_MOCK_TOUCH_ID="$state" "$work/check" "$work/vault" "$mode"
    done
    continue
  fi
  "$work/check" "$work/vault" "$mode" || {
    status=$?
    if [[ "$status" -eq 77 ]]; then
      echo "SKIP: the cross-build unlock requires enrolled Touch ID."
    fi
    exit "$status"
  }
done
