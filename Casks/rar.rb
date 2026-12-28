# Adapted from Homebrew/homebrew-cask Casks/r/rar.rb at fb0b862b488a16d3413d0087f2a495ed39069e8a.
# BSD-2-Clause: see LICENSES/Homebrew-BSD-2-Clause.txt.
cask "rar" do
  arch arm: "arm64", intel: "x64"

  on_arm do
    version "7.30"
    sha256 "c13cb0b0c28c20c2665183641cb98e603208f4ed0bce25eadaffa757ef4c2a49"

    livecheck do
      url "https://www.rarlab.com/download.htm"
      regex(/>\s*RAR\s+for\s+macOS\s+ARM64\s+v?(\d+(?:\.\d+)+)\s*</i)
    end

    depends_on macos: :golden_gate
  end
  on_intel do
    # RARLAB no longer lists an Intel download. Keep the last Homebrew x64 release.
    version "7.23"
    sha256 "da1fb3c3d7748136c9b369b683d574b372cb1ed049a634a81f85d93918346d8f"

    livecheck do
      skip "RARLAB no longer lists macOS Intel releases"
    end

    depends_on macos: :tahoe
  end

  url "https://www.rarlab.com/rar/rarmacos-#{arch}-#{version.no_dots}.tar.gz"
  name "RAR Archiver"
  desc "Archive manager for data compression and backups"
  homepage "https://www.rarlab.com/"

  binary "rar/rar"
  binary "rar/unrar"
  artifact "rar/default.sfx", target: "#{HOMEBREW_PREFIX}/lib/default.sfx"
  artifact "rar/rarfiles.lst", target: "#{HOMEBREW_PREFIX}/etc/rarfiles.lst"

  zap :not_required
end
