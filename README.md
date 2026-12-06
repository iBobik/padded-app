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
