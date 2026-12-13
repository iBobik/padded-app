cask "padded" do
  version "7ffdbb70441fb045f8573d7b115634c1c730221c"
  sha256 "c6007e42590b6fc30050ec1d7c62bb1c51e8e497a383654dc52f76a25061aeb9"

  url "https://github.com/iBobik/padded-app/releases/download/build-7ffdbb70441fb045f8573d7b115634c1c730221c/Padded-7ffdbb70441fb045f8573d7b115634c1c730221c-arm64.zip"
  name "Padded"
  desc "Open macOS account desktops in separate fullscreen Spaces"
  homepage "https://github.com/iBobik/padded-app"

  depends_on arch: :arm64
  depends_on macos: :tahoe

  app "Padded.app"
end
