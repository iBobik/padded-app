cask "padded" do
  version "d9cb2ba63fe95cb3bf2d401133479d0ac4481faf"
  sha256 "c93db2567ce50ac4cdd74cc67673312e56eb83bbfa686c05010a2079bfe482fe"

  url "https://github.com/iBobik/padded-app/releases/download/build-d9cb2ba63fe95cb3bf2d401133479d0ac4481faf/Padded-d9cb2ba63fe95cb3bf2d401133479d0ac4481faf-arm64.zip"
  name "Padded"
  desc "Open macOS account desktops in separate fullscreen Spaces"
  homepage "https://github.com/iBobik/padded-app"

  depends_on arch: :arm64
  depends_on macos: :tahoe

  app "Padded.app"
end
