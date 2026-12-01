# Homebrew cask for our own tap (github.com/lastclipboard/homebrew-tap, file Casks/lastclipboard.rb).
# Users install with:  brew install --cask lastclipboard/tap/lastclipboard
# Update version and sha256 for every release (shasum -a 256 build/LastClipboard.dmg).
cask "lastclipboard" do
  version "1.0.1"
  sha256 "58688c1d64ae7ee7c73975e89e50a03db4cedfccd0e9aadb5667543693115590"

  url "https://github.com/lastclipboard/lastclipboard/releases/download/v#{version}/LastClipboard.dmg"
  name "LastClipboard"
  desc "Clipboard history in the menu bar"
  homepage "https://lastclipboard.github.io/lastclipboard/"

  depends_on macos: ">= :sonoma"

  app "LastClipboard.app"

  zap trash: [
    "~/Library/Application Support/LastClipboard",
    "~/Library/Preferences/io.github.lastclipboard.LastClipboard.plist",
  ]

  caveats <<~EOS
    LastClipboard is not signed with a paid Apple certificate.
    On first launch, open System Settings → Privacy & Security and click "Open Anyway".
  EOS
end
