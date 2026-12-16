cask "sct-chromium" do
  arch arm: "Mac_Arm", intel: "Mac"

  on_arm do
    version "162.0.8221.0,1774315"
    sha256 "076c7cebcacd3f7948cfd5574e47de21f778d9f444b0cbcafbb6e38b960bd632"

    depends_on macos: :golden_gate
  end
  on_intel do
    version "162.0.8221.0,1774322"
    sha256 "a2b9f22f62f3cd7b7d58fcf0b1f4cb4baf87ce4129c98e1c90f3235ac19c17c7"

    depends_on macos: :tahoe
  end

  url "https://storage.googleapis.com/chromium-browser-snapshots/#{arch}/#{version.csv.second}/chrome-mac.zip"
  name "Chromium"
  desc "Native Chromium browser snapshot"
  homepage "https://www.chromium.org/"

  livecheck do
    url "https://storage.googleapis.com/chromium-browser-snapshots/#{arch}/LAST_CHANGE"
    regex(/\A\s*(\d+)\s*\z/)
    strategy :page_match do |page, regex|
      match = page.match(regex)
      next if match.blank?

      # Snapshot updates require reviewing chrome/VERSION at the new REVISIONS commit.
      "#{version.csv.first},#{match[1]}"
    end
  end

  app "chrome-mac/Chromium.app"

  caveats <<~EOS
    This is a pinned upstream snapshot, not a stable Chromium release.
    Chromium snapshots may fail macOS signing or Gatekeeper checks.
    This cask does not bypass macOS security protections.
  EOS
end
