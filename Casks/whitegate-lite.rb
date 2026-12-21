cask "whitegate-lite" do
  version "0.3.1"
  sha256 "a60691c928a22a87bc41a902c0b5ebd4aa64e9ddafb0bdcaf2176593a22339f3"

  on_arm do
    depends_on macos: :golden_gate
  end
  on_intel do
    depends_on macos: :tahoe
  end

  url "https://github.com/wainohito/whitegate/releases/download/v#{version}/WhiteGate-Lite-#{version}.pkg"
  name "WhiteGate Lite"
  desc "Network monitor that shows which programs connect where"
  homepage "https://github.com/wainohito/whitegate"

  livecheck do
    url :url
    strategy :github_latest
  end

  pkg "WhiteGate-Lite-#{version}.pkg"

  # The upstream uninstaller keeps the whitegated service while Olaireky still uses it.
  # --keep-log preserves the shared log and rules across upgrades.
  uninstall quit:   "org.whitegate.WhiteGateLite",
            script: {
              executable: "/usr/local/libexec/whitegate/uninstall",
              args:       ["--app", "whitegate", "--keep-log"],
              sudo:       true,
            }

  zap trash: "~/Library/Preferences/org.whitegate.WhiteGateLite.plist"

  caveats <<~EOS
    The upstream universal installer is not signed with an Apple Developer ID.
    It installs the root service whitegated as a LaunchDaemon, shared with
    Olaireky, plus /usr/local/bin/whitegatectl.

    Uninstall keeps the log and rules in:
      /Library/Application Support/WhiteGate
    Remove them after both WhiteGate Lite and Olaireky are uninstalled:
      sudo rm -rf "/Library/Application Support/WhiteGate"

    This cask does not bypass macOS installer trust or Gatekeeper checks.
  EOS
end
