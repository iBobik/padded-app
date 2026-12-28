cask "padded" do
  version "c72b020265d17e8c4a8bbca2c556c2d862126b65"
  sha256 "036c446e6c10565d2d69eae54e066358532b0e46f384e9b6fb80bb3b87baff9e"

  url "https://github.com/iBobik/padded-app/releases/download/build-c72b020265d17e8c4a8bbca2c556c2d862126b65/Padded-c72b020265d17e8c4a8bbca2c556c2d862126b65-arm64.zip"
  name "Padded"
  desc "Open macOS account desktops in separate fullscreen Spaces"
  homepage "https://github.com/iBobik/padded-app"

  depends_on arch: :arm64
  depends_on macos: :tahoe

  app "Padded.app"
end
