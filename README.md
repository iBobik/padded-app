# Padded

Padded is a macOS app for opening the desktop of another local macOS account
in a separate fullscreen Space.

## Install with Homebrew

Padded releases target **Apple Silicon and macOS 26 or later**. The Homebrew
commands are available once the first release has been added to the tap.

```sh
brew tap iBobik/padded https://github.com/iBobik/padded-app
brew install --cask iBobik/padded/padded
```

Padded is signed with a project-owned, self-signed certificate. The app is
not notarized by Apple, so macOS may require you to approve it under
**System Settings → Privacy & Security** before opening it.

## Update

Quit Padded before updating:

```sh
brew update
brew upgrade --cask iBobik/padded/padded
```

## Verify a release

Release ZIPs are published in [GitHub Releases](https://github.com/iBobik/padded-app/releases)
and versioned by their full Git commit SHA. Homebrew checks the ZIP against the
SHA-256 recorded in the cask. To verify that the ZIP came from the release
workflow for a specific commit, see
[Verifying Padded releases](docs/VERIFYING_RELEASES.md).

## Check the app locally

Run `bash scripts/check-padded-offline.sh` on macOS to check display sizing and
desktop input without a VNC connection.

**Relace → Otestovat místní schránku…** checks a sample with Unicode text,
HTML and a link on two temporary pasteboards. It also checks that a file
selection is rejected. It does not access the general clipboard or transfer
data between accounts.

**Relace → Nekomprimovaný obraz RAW pro nová připojení** requests uncompressed
video on subsequent connections. This trades more local traffic for less
compression work. Leave it off for the default ZRLE preference. Reconnect
after toggling to compare modes at the same display size.

## License and source

Padded is distributed under [GPL-3.0-or-later](LICENSE). See
[third-party notices](THIRD_PARTY_NOTICES.md) for bundled components. Each
release includes its complete corresponding source as a separate download.
On Apple Silicon with macOS 26+, Xcode tools, CMake and Perl, unpack that archive
and run `bash scripts/build-padded.sh --adhoc` for a locally signed build with
no project certificate. The dependency archives included in the download let
the build run without downloading source. The app is built at
`.build/padded-adhoc/Padded.app`.

## Connecting a domain

Open Padded from the Mac's active local desktop. If the domain is signed
out, choose **Přihlásit a připojit** to request a new graphical session
with the saved or entered password. This path is experimental. You can
also sign in using Fast User Switching and switch back without logging
out of the domain. Padded reconnects to an existing session as before.

Padded also rejects nested connections and disconnects if the console or
session identities change. These local checks cannot verify which desktop
Screen Sharing actually sends.

## Local Screen Sharing identity

Padded requires Apple RSA/SRP (RFB security type 33) on `127.0.0.1:5900`.
It remembers the first RSA public key after successful authentication and checks
the fingerprint before unlocking a saved password on later connections. If
Screen Sharing legitimately changes its key, choose **Relace → Zapomenout
identitu místního serveru…** and reconnect. There is no fallback to type 30.

The fingerprint checks key continuity. It is not independent verification of
the first key or proof that subsequent display and input traffic is protected.
