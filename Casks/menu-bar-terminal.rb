cask "menu-bar-terminal" do
  version "0.2.2"
  sha256 "aa9c0e31acb4d0b923e95ce5de3f0708d427cfe24e7f8a0e03c309e70fcf2254"

  url "https://github.com/T-Agarwal245/menu-bar-terminal/releases/download/v#{version}/Menu-Bar-Terminal-#{version}.dmg"
  name "Menu Bar Terminal"
  desc "Menu bar zsh terminal with searchable session history"
  homepage "https://github.com/T-Agarwal245/menu-bar-terminal"

  livecheck do
    url :url
    strategy :github_latest
  end

  auto_updates true
  depends_on macos: :ventura

  app "Menu Bar Terminal.app"

  uninstall quit: "local.menubarterminal.app"

  zap trash: [
    "~/Library/Application Support/MenuBarTerminal",
    "~/Library/Caches/local.menubarterminal.app",
    "~/Library/HTTPStorages/local.menubarterminal.app",
    "~/Library/Preferences/local.menubarterminal.app.plist",
  ]

  caveats <<~EOS
    Menu Bar Terminal is not notarized, so macOS blocks its first launch.
    Open it once, then go to System Settings > Privacy & Security and
    choose Open Anyway.
  EOS
end
