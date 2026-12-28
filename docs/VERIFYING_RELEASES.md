# Verifying Padded releases

The [release workflow](../.github/workflows/release.yml) builds the tip commit
of each push to `master` on a GitHub-hosted macOS runner. Changes only to the
cask do not trigger builds. A separate runner signs the prepared app and
its session library with the project's self-signed certificate. The workflow
attests both the **final ZIP** and the **complete corresponding source**
archive, `Padded-<commit>-source.tar.gz`.

The release allows up to five [build attempts](../.github/workflows/build-padded.yml)
on `macos-26` and five [signing attempts](../.github/workflows/sign-padded.yml)
alternating between `macos-26-intel` and `macos-26`, starting with Intel.
Signing retries reuse the completed build. Each [retry check](../.github/workflows/runner-capacity.yml)
requires GitHub's hosted runner acquisition failure annotation for the preceding
job in the current run attempt, with no runner assigned and no steps started.
A build or signing error, manual cancellation or missing evidence blocks the retry.
Check the `publish` job for the release
outcome: earlier jobs may still be marked unsuccessful after recovery.
The parent workflow attests and publishes the same signed artifact by ID.

The full source commit SHA is the version. The `build-<SHA>` Git tag is
created during publication to host the release; it does not trigger the build.
Before updating the Homebrew cask, the workflow downloads and verifies the ZIP
at the same public URL Homebrew will use and checks the public source archive.
If `master` moves while a build is
running, that build cannot overwrite the cask for a newer commit.

## Check the downloaded ZIP

1. Find `Casks/padded.rb` at the revision that distributes the release you are
   checking. Download the ZIP from the URL in that cask and compare its SHA-256
   with the cask's `sha256` value.
2. Set `EXPECTED_COMMIT` to the full commit SHA you expect. If you are checking
   an audited release, obtain that SHA directly from the audit report. Releases
   are automatic, so an attestation does not imply the commit was audited.
3. Use a recent GitHub CLI to verify the attestation:

   ```sh
   shasum -a 256 "Padded-$EXPECTED_COMMIT-arm64.zip"
   gh attestation verify "Padded-$EXPECTED_COMMIT-arm64.zip" \
     --repo iBobik/padded-app \
     --source-digest "$EXPECTED_COMMIT" \
     --source-ref refs/heads/master \
     --signer-workflow iBobik/padded-app/.github/workflows/release.yml \
     --signer-digest "$EXPECTED_COMMIT" \
     --deny-self-hosted-runners
   ```

To verify the corresponding source archive, use the same `gh attestation verify`
command with `Padded-$EXPECTED_COMMIT-source.tar.gz` in place of the ZIP.
The source archive contains the exact Padded checkout and three pinned
dependency archives under `dependencies/`, with checksums in `SHA256SUMS`.
See the [build instructions](../README.md#license-and-source).

## What this establishes

- **Cask checksum:** The ZIP matches the one referenced by that cask revision.
  Homebrew performs this check automatically.
- **Code signature:** The app and its libraries are signed with a self-signed
  certificate. The signature is checked on the runner; the release has no
  Apple-issued Developer ID or notarization ticket.
- **GitHub attestation:** The exact ZIP is tied to the specified source commit,
  `master` branch, and workflow revision on a GitHub-hosted runner. Homebrew
  does not perform this attestation check automatically.

Review the workflow at the expected commit, along with its pinned actions,
build scripts, dependency archives, and library patches. The build log records
the Xcode, CMake, and OpenSSL versions. The evidence still relies on the runner,
the toolchain, and build inputs. Independent reproducibility of the unsigned
build has not been verified.
