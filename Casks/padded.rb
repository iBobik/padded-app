cask "padded" do
  version "8a2e50ee0a11f0388de5deda0c49fb7b54ad4228"
  sha256 "0300489400c5d6919de3da3245c106f23a43b3992fc20d190dce82236ce6a316"

  url "https://github.com/iBobik/padded-app/releases/download/build-8a2e50ee0a11f0388de5deda0c49fb7b54ad4228/Padded-8a2e50ee0a11f0388de5deda0c49fb7b54ad4228-arm64.zip"
  name "Padded"
  desc "Open macOS account desktops in separate fullscreen Spaces"
  homepage "https://github.com/iBobik/padded-app"

  depends_on arch: :arm64
  depends_on macos: :tahoe

  app "Padded.app"
end
