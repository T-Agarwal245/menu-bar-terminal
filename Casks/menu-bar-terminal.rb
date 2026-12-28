cask "menu-bar-terminal" do
  version "0.3.0"
  sha256 "3ee5f3f8fd8973630f57215e47243ad35d13bab660d4137d33e94e954129a741"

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
