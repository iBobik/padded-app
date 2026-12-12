cask "padded" do
  version "50463f7ddae70d5b0bd103e18c917f4224a627d3"
  sha256 "5d26e9209502eb1973e0749d3477377985f0ce31be0845fb00e76ea8dedc1e1b"

  url "https://github.com/iBobik/padded-app/releases/download/build-50463f7ddae70d5b0bd103e18c917f4224a627d3/Padded-50463f7ddae70d5b0bd103e18c917f4224a627d3-arm64.zip"
  name "Padded"
  desc "Open macOS account desktops in separate fullscreen Spaces"
  homepage "https://github.com/iBobik/padded-app"

  depends_on arch: :arm64
  depends_on macos: :tahoe

  app "Padded.app"
end
