cask "padded" do
  version "17d454a38856611c608a4c3a140b5629b6b1b587"
  sha256 "b6ab0f4a39a0b3d5c2e5a3400d8c2e339dd62e9d4d864fc18a478e4a85a45196"

  url "https://github.com/iBobik/padded-app/releases/download/build-17d454a38856611c608a4c3a140b5629b6b1b587/Padded-17d454a38856611c608a4c3a140b5629b6b1b587-arm64.zip"
  name "Padded"
  desc "Open macOS account desktops in separate fullscreen Spaces"
  homepage "https://github.com/iBobik/padded-app"

  depends_on arch: :arm64
  depends_on macos: :tahoe

  app "Padded.app"
end
