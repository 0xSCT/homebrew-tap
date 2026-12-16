# Update and install the Chromium cask

A **cask** is a Ruby file that installs a finished app. Unlike a formula it
builds nothing, so there is **no bottle**: the "binary" is the upstream ZIP,
pinned by URL and SHA-256 in `Casks/sct-chromium.rb`.

This walkthrough moves the cask to a new Chromium snapshot and installs it on
this Mac. It used snapshot `1774315` (ARM) and `1774322` (Intel), both
Chromium `162.0.8221.0`.

```mermaid
flowchart LR
    lc[LAST_CHANGE per arch] -->|position| sha[commit SHA via crrev]
    sha -->|chrome/VERSION| ver[app version]
    lc -->|download chrome-mac.zip| hash[SHA-256]
    ver --> rb[Casks/sct-chromium.rb]
    hash --> rb
    rb -->|brew style + audit| ok[checked cask]
    ok -->|brew install --cask| app[/Applications/Chromium.app]
```

## How the cask is wired

```ruby
arch arm: "Mac_Arm", intel: "Mac"

on_arm do
  version "162.0.8221.0,1774315"
  sha256 "076c7c…"
end
on_intel do
  version "162.0.8221.0,1774322"
  sha256 "a2b9f2…"
end

url "https://storage.googleapis.com/chromium-browser-snapshots/#{arch}/#{version.csv.second}/chrome-mac.zip"
```

`version` holds two comma-separated values: the app version, then the
snapshot **position** (Chromium's commit number). The URL uses the position;
Homebrew shows the app version. ARM and Intel snapshots are built separately,
so their positions usually differ.

## 1. Find the newest snapshot positions

```sh
for arch in Mac_Arm Mac; do
  printf '%s ' "$arch"
  curl -fsSL "https://storage.googleapis.com/chromium-browser-snapshots/$arch/LAST_CHANGE"
  echo
done
```

The cask's livecheck reads the same file:

```sh
brew livecheck --cask 0xsct/tap/sct-chromium
```

Livecheck only knows the position. It copies the *old* app version into its
answer, so always look up the real version in the next step.

## 2. Find the app version for each position

A position maps to a commit through `cr-rev`. The version is in that commit's
`chrome/VERSION` file:

```sh
for pos in 1774315 1774322; do
  sha=$(curl -fsSL "https://cr-rev.appspot.com/_ah/api/crrev/v1/redirect/$pos" | jq -r .git_sha)
  printf '%s %s ' "$pos" "$sha"
  curl -fsSL "https://chromium.googlesource.com/chromium/src/+/$sha/chrome/VERSION?format=TEXT" \
    | base64 -d | cut -d= -f2 | paste -sd. -
done
```

`VERSION` holds `MAJOR`, `MINOR`, `BUILD` and `PATCH` lines; the loop joins
them into `162.0.8221.0`. The two arches can land on different versions if a
version bump happened between their positions. Each `on_arm`/`on_intel` block
then gets its own version.

## 3. Hash the downloads

Download each ZIP once and hash the exact bytes:

```sh
tmp=$(mktemp -d)
curl -fsSL -o "$tmp/arm.zip"   https://storage.googleapis.com/chromium-browser-snapshots/Mac_Arm/1774315/chrome-mac.zip
curl -fsSL -o "$tmp/intel.zip" https://storage.googleapis.com/chromium-browser-snapshots/Mac/1774322/chrome-mac.zip
shasum -a 256 "$tmp"/*.zip
unzip -l "$tmp/arm.zip" | grep -c 'chrome-mac/Chromium.app/Contents/Info.plist'   # expect 1
rm -rf "$tmp"
```

The `unzip` check confirms the layout still matches the cask's
`app "chrome-mac/Chromium.app"` line.

## 4. Edit the cask

Change only the two `version` and two `sha256` lines in
`Casks/sct-chromium.rb`. Also update the version in the README package table.

## 5. Check it without installing

```sh
brew style Casks/sct-chromium.rb
brew audit --cask --strict 0xsct/tap/sct-chromium
brew fetch --cask 0xsct/tap/sct-chromium   # downloads and verifies SHA-256
```

`brew fetch` is what CI runs for changed remote casks
(`tap_ci.rb remote-casks`). A wrong hash fails here, before anything is
installed.

These commands need the checkout linked as tap `0xsct/tap` and trusted; see
step 1 of [build-a-bottle.md](build-a-bottle.md).

## 6. Install on this Mac

```sh
brew install --cask 0xsct/tap/sct-chromium      # first time
brew upgrade --cask 0xsct/tap/sct-chromium      # after a version change
/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' /Applications/Chromium.app/Contents/Info.plist
```

### "Chromium is damaged and can't be opened"

Snapshots are only ad-hoc signed and not notarized. Files downloaded by
Homebrew carry the `com.apple.quarantine` attribute, and Gatekeeper refuses
un-notarized quarantined apps with this message. The app is not broken.

To open it anyway, remove the attribute yourself:

```sh
xattr -dr com.apple.quarantine /Applications/Chromium.app
```

This is your decision for this one app. The cask deliberately does not do it
for you; see the README's Gatekeeper note. Repeat it after every upgrade,
because each upgrade downloads a new quarantined copy.

## How this tap does it in CI

There is no bottle build for casks. When a PR changes `Casks/sct-chromium.rb`,
`tests.yml` runs `brew fetch --cask` on it, so the pinned SHA-256 is checked
against the real download. Nothing is built or published; after merge, users
download straight from Google's snapshot bucket.

## Clean up

```sh
brew uninstall --cask 0xsct/tap/sct-chromium
rm -rf "$HOME/Library/Application Support/Chromium"   # profile; uninstall keeps it
```
