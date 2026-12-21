cask "olaireky" do
  version "0.1.2"
  sha256 "c2a6c0e93a4067cd5b6180853dba9b45714260be1c90969af0b475f37ebdd45b"

  on_arm do
    depends_on macos: :golden_gate
  end
  on_intel do
    depends_on macos: :tahoe
  end

  url "https://github.com/wainohito/olaireky/releases/download/v#{version}/Olaireky-#{version}.pkg"
  name "Olaireky"
  desc "Per-app network traffic history viewer"
  homepage "https://github.com/wainohito/olaireky"

  livecheck do
    url :url
    strategy :github_latest
  end

  pkg "Olaireky-#{version}.pkg"

  # The upstream uninstaller keeps the whitegated service while WhiteGate Lite still uses it.
  # --keep-log preserves the shared traffic log across upgrades.
  uninstall quit:   "org.olaireky.Olaireky",
            script: {
              executable: "/usr/local/libexec/whitegate/uninstall",
              args:       ["--app", "olaireky", "--keep-log"],
              sudo:       true,
            }

  zap trash: "~/Library/Preferences/org.olaireky.Olaireky.plist"

  caveats <<~EOS
    The upstream universal installer is not signed with an Apple Developer ID.
    It installs the root service whitegated as a LaunchDaemon, shared with
    WhiteGate Lite, unless a same or newer whitegated is already installed.

    Uninstall keeps the traffic log in:
      /Library/Application Support/WhiteGate
    Remove it after both Olaireky and WhiteGate Lite are uninstalled:
      sudo rm -rf "/Library/Application Support/WhiteGate"

    This cask does not bypass macOS installer trust or Gatekeeper checks.
  EOS
end
