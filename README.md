# SCT Homebrew Tap

[![brew test-bot](https://img.shields.io/github/actions/workflow/status/0xSCT/homebrew-tap/tests.yml?branch=main&label=brew%20test-bot&logo=githubactions&logoColor=white)](https://github.com/0xSCT/homebrew-tap/actions/workflows/tests.yml)
[![License: MIT](https://img.shields.io/github/license/0xSCT/homebrew-tap)](LICENSE)
[![macOS: ARM 27+ | Intel 26+](https://img.shields.io/badge/macOS-ARM%2027%2B%20%7C%20Intel%2026%2B-000000?logo=apple&logoColor=white)](#limits)
[![brew tap: 0xsct/tap](https://img.shields.io/badge/brew%20tap-0xsct%2Ftap-FBB040?logo=homebrew&logoColor=white)][01]
[![Last commit](https://img.shields.io/github/last-commit/0xSCT/homebrew-tap/main)](https://github.com/0xSCT/homebrew-tap/commits/main)

Personal Homebrew packages for native macOS development on ARM
(macOS 27+) and Intel (macOS 26+). Graphics libraries ship static `.a`
archives. `0xSCT/homebrew-tap` is the tap `0xsct/tap`.

## Packages

| Package here | Version | Why this tap needs it |
| --- | --- | --- |
| `imgui` | 1.93.1 | Missing from core; includes static SDL2 and OpenGL3 backends |
| `sdl2-static` | 2.32.10 | Official `sdl2` now points to the SDL3-backed compatibility library |
| `sdl3-static` | 3.4.22 | Static-only variant of official SDL3 |
| `raygui` | 5.0 | Missing from core; installs a header and static implementation |
| `raylib-static` | 6.2 | Official raylib has a static archive but disables JPEG decoding |
| `openssl@1.1` | 1.1.1w | Removed from core; end-of-life, keg-only, for legacy software only |
| `swiftdc` | 2026-12-14 snapshot | Swift and Objective-C metadata and ARM64 Mach-O decompilation |
| `remill` | 6.0.1 | Machine code to LLVM bitcode library and `remill-lift` CLI |
| `llvm-sct` | 23.1.5, revision 1 | Current official macOS bottles do not cover Intel |
| `lldb-sct` | 23.1.5, revision 1 | Current official macOS bottles do not cover Intel |
| `rar` | ARM 7.30 / Intel 7.23 | RARLAB `rar` and `unrar`; official cask disabled |
| `sct-chromium` | 162.0.8221.0 | Official cask is disabled; this tap pins native snapshot downloads |
| `sct-gstreamer-runtime` | 1.28.8 | Official SDK cask is disabled; installs the universal runtime |
| `sct-gstreamer-development` | 1.28.8 | Installs the matching universal SDK, including static archives |
| `sct-aseprite` | 1.3.18.7 | Installs your host-built app, without distributing binaries |
| `whitegate-lite` | 0.3.1 | Not in Homebrew; upstream universal installer for the macOS network monitor |
| `olaireky` | 0.1.2 | Not in Homebrew; upstream universal installer for the per-app traffic viewer |

Each package was checked against the [official package index][09] first.
Custom variants use distinct names so they never replace official packages.
The official RAR, Chromium and GStreamer casks were disabled for failing
Gatekeeper checks. This tap *does not fix* upstream signing or
remove macOS security protections.

## Install

Push tap changes to GitHub first; fully qualified names add the tap.

```sh
brew install 0xsct/tap/imgui
brew install 0xsct/tap/sdl2-static 0xsct/tap/sdl3-static
brew install 0xsct/tap/raylib-static 0xsct/tap/raygui
brew install 0xsct/tap/openssl@1.1
```

```sh
brew install 0xsct/tap/swiftdc 0xsct/tap/remill
```

SwiftDC uses a pinned stable `master` snapshot and its SwiftPM lockfile.
The tap builds it on ARM and Intel; its decoder handles ARM64 instructions
only, regardless of host CPU. The Intel build applies a small Swift 6.3
compatibility patch. Native research fixtures still require Apple Silicon.
Remill uses Homebrew `llvm@22` and installs `remill-lift` alongside `remill-lift-22`.

Compilers on ARM: use the official packages.

```sh
brew install llvm lldb
```

Compilers on Intel: CI does not publish these bottles, so they build from source.

```sh
brew install 0xsct/tap/llvm-sct 0xsct/tap/lldb-sct
```

Upstream binary casks:

```sh
brew install --cask 0xsct/tap/rar
brew install --cask 0xsct/tap/sct-chromium
brew install --cask 0xsct/tap/sct-gstreamer-development
brew install --cask 0xsct/tap/whitegate-lite 0xsct/tap/olaireky
```

WhiteGate Lite and Olaireky share one root service, `whitegated`, installed
as a LaunchDaemon with `/usr/local/bin/whitegatectl`. Their universal
installers are not signed with an Apple Developer ID. Uninstalling one keeps
the service while the other remains; uninstalling both removes it but keeps
the log in `/Library/Application Support/WhiteGate`.

The development cask pulls in its matching runtime. Use a clean host: the
SDK installs to `/Library/Frameworks/GStreamer.framework`, not a Homebrew
Cellar, and another SDK release can replace files there.

Formulae build from source until bottles are published. Intel
dependencies may also build from source; official Intel bottles are
no longer maintained.

## Use the static libraries

`sdl2-static`, `sdl3-static`, `raylib-static`, `llvm-sct` and `lldb-sct`
are **keg-only**: Homebrew does not link them into the shared prefix.
Find their paths with `brew --prefix`.

```sh
brew --prefix 0xsct/tap/sdl2-static
brew --prefix 0xsct/tap/sdl3-static
brew --prefix 0xsct/tap/raylib-static
```

Use headers from `include/`, archives from `lib/`, and metadata from
`lib/pkgconfig/` or `lib/cmake/`. SDL2, SDL3 and [Raylib][11] install
static CMake targets. Raylib enables *JPEG decoding*; SDL2 keeps
rendering, Metal and controllers.

[ImGui][12] provides the pkg-config modules `imgui`, `imgui_impl_sdl2`
and `imgui_impl_opengl3`. This headless **Bash** example needs
`0xsct/tap/imgui` and `pkgconf`:

```bash
set -euo pipefail
imgui_prefix=$(brew --prefix 0xsct/tap/imgui)
sdl2_prefix=$(brew --prefix 0xsct/tap/sdl2-static)
export PKG_CONFIG_PATH="$imgui_prefix/lib/pkgconfig:$sdl2_prefix/lib/pkgconfig"

cat > imgui-consumer.cpp <<'CPP'
#include <imgui.h>
#include <backends/imgui_impl_sdl2.h>
#include <backends/imgui_impl_opengl3.h>
#include <cassert>

int main() {
  IMGUI_CHECKVERSION();
  ImGuiContext *context = ImGui::CreateContext();
  assert(context != nullptr && ImGui::GetCurrentContext() == context);
  auto *volatile sdl_backend = &ImGui_ImplSDL2_InitForOpenGL;
  auto *volatile gl_backend = &ImGui_ImplOpenGL3_Init;
  assert(sdl_backend != nullptr && gl_backend != nullptr);
  ImGui::DestroyContext(context);
  assert(ImGui::GetCurrentContext() == nullptr);
  return 0;
}
CPP

pkg_flags=$(pkgconf --cflags --libs --static imgui_impl_sdl2 imgui_impl_opengl3)
# Decode pkgconf's shell quoting into a Bash array without executing its output.
flags=()
while IFS= read -r -d '' flag; do
  flags+=("$flag")
done < <(brew ruby -e 'require "shellwords"; STDIN.read.shellsplit.each { |flag| print flag, "\0" }' <<< "$pkg_flags")
for i in "${!flags[@]}"; do
  case "${flags[$i]}" in
    -limgui|-limgui_impl_sdl2|-limgui_impl_opengl3)
      flags[$i]="$imgui_prefix/lib/lib${flags[$i]#-l}.a" ;;
    -lSDL2)
      flags[$i]="$sdl2_prefix/lib/libSDL2.a" ;;
  esac
done
xcrun clang++ -std=c++17 -arch "$(uname -m)" -isysroot "$(xcrun --show-sdk-path)" \
  imgui-consumer.cpp -o imgui-consumer "${flags[@]}"
./imgui-consumer
```

`--static` adds private dependencies but does not force archive selection,
so the loop swaps graphics `-l` flags for `.a` paths in place, keeping
pkgconf's order.

Do not define `RAYGUI_IMPLEMENTATION` in your application when linking
the installed `libraygui.a`. macOS system frameworks and runtime
libraries stay dynamic; this tap does not promise a fully static
executable.

### GStreamer SDK

Universal static archives (ARM and Intel), headers and link metadata:

```text
/Library/Frameworks/GStreamer.framework/Versions/1.0/include/
/Library/Frameworks/GStreamer.framework/Versions/1.0/lib/
/Library/Frameworks/GStreamer.framework/Versions/1.0/lib/pkgconfig/
/Library/Frameworks/GStreamer.framework/Versions/1.0/lib/gstreamer-1.0/
```

`-framework GStreamer` links the shared framework. Static plugins need
their archives plus `GST_PLUGIN_STATIC_DECLARE` and
`GST_PLUGIN_STATIC_REGISTER`; some depend on shared-only libraries.

Do not mix libraries from this SDK with the official Homebrew GStreamer
formula in one application.

## Aseprite: build on your host

The cask installs your own build of 1.3.18.7; GitHub never builds,
fetches or uploads Aseprite.

1. Use the [complete-source release ZIP][13], not GitHub's generic source ZIP.
2. Use its matching [Skia SDK tag `m124-08a5439a6b`][14]. Keep the full
   SDK, including headers, auxiliary archives and ICU data.
3. Install CMake and Ninja, and use Xcode's native macOS SDK.
4. Follow that release's [build instructions][15] or its interactive `build.sh`.
5. Build `arm64` on the ARM Mac and `x86_64` on the Intel Mac.

The 1.3.18.7 CMake build does not create the `.icns` files its
`Info.plist` names, so the app has no icon. From the source tree, generate
them from the bundled PNGs and re-sign the bundle:

```sh
app=build/bin/Aseprite.app
for pair in ase:Aseprite doc:Document ext:Extension; do
  p=${pair%%:*} dir=$(mktemp -d)/icon.iconset
  mkdir "$dir"
  cp "data/icons/${p}16.png"  "$dir/icon_16x16.png"
  cp "data/icons/${p}32.png"  "$dir/icon_16x16@2x.png"
  cp "data/icons/${p}32.png"  "$dir/icon_32x32.png"
  cp "data/icons/${p}64.png"  "$dir/icon_32x32@2x.png"
  cp "data/icons/${p}128.png" "$dir/icon_128x128.png"
  cp "data/icons/${p}256.png" "$dir/icon_128x128@2x.png"
  cp "data/icons/${p}256.png" "$dir/icon_256x256.png"
  if [ "$p" = ase ]; then
    cp data/icons/hd/asehd.png "$dir/icon_256x256@2x.png"
    cp data/icons/hd/asehd.png "$dir/icon_512x512.png"
  fi
  iconutil -c icns "$dir" -o "$app/Contents/Resources/${pair#*:}.icns"
done
codesign --force --deep --sign - "$app"
```

Then package and install:

```sh
version=1.3.18.7
arch=$(uname -m)
ditto -c -k --sequesterRsrc --keepParent build/bin/Aseprite.app \
  "$HOME/Downloads/Aseprite-$version-$arch.zip"
brew install --cask 0xsct/tap/sct-aseprite
```

The ZIP must have `Aseprite.app` at its root. Local builds differ, so
only this cask uses `sha256 :no_check`; remote casks pin SHA-256.
Build the next version before updating or upgrading the cask.
With `:no_check`, Homebrew reuses its cached ZIP. After rebuilding the
same version, delete `$(brew --cache --cask 0xsct/tap/sct-aseprite)`
before `brew reinstall --cask`.

Local and snapshot apps are ad-hoc signed, not notarized. If macOS says
the app "is damaged", run
`xattr -dr com.apple.quarantine /Applications/Aseprite.app` (or
`Chromium.app`) yourself. The casks never do this for you.

## Python

Your pyenv and default Python 3.14.11 are untouched. LLVM/LLDB use
Homebrew `python@3.15`; do not import LLDB's Python 3.15 extension
into pyenv Python 3.14.

## CI and publication

```mermaid
flowchart LR
    Push[Your commit and push] --> PR[Open or update pull request]
    PR --> Tests[Syntax, downloads and native builds]
    Tests --> Review[Review passing checks]
    Review --> Publish[Run publish with PR number and reviewed SHA]
    Publish --> Releases[GitHub Releases bottles and bottle metadata]
```

`tests.yml` runs on pull requests and pushes to `main`. Active formulae
build natively on an ARM macOS 27 runner, pass `brew test`, and must
pass bottle identity, version and hash checks.
Core dependencies are never bottled here. Casks reuse checksum-checked
upstream binaries.

After review, open **Actions → brew pr-pull → Run workflow**. Supply the PR
number and the exact reviewed head SHA. The publisher rejects stale heads,
failed reruns and incomplete bottle sets, then pushes bottle metadata to
`main`. It never bypasses branch protection. Upload and push are not
atomic: a late push failure can leave bottles without updated metadata.

### Intel CI pause

Hosted Intel runners are too slow and fail, so CI builds and publishes
ARM bottles only. Intel bottles already published stay; new versions
build from source on Intel. To re-enable, set `INTEL_CI_ENABLED = true`
in `.github/scripts/tap_ci.rb` and restore the commented `x86_64` matrix
entry in `.github/workflows/tests.yml`.

### Compiler CI pause

`llvm-sct` and `lldb-sct` CI builds and bottles are paused. LLVM keeps
its full upstream build, including PGO, which may exceed a hosted Intel
runner. Compiler-only PRs are source-only: merge without the publisher.

To re-enable, set `COMPILER_CI_ENABLED = true` in
`.github/scripts/tap_ci.rb` and bump both compiler formula revisions or
versions. Toggle both together: LLDB depends on LLVM. Compiler bottles
are Intel-only, so this also needs Intel CI enabled.

## Maintenance

* Update the upstream URL/version and its SHA-256 together.
* Use `revision` for same-version rebuilds; rebuild static dependents
  when needed.
* Keep both GStreamer SDK casks on the same release.
* Keep `SDL2`/`SDL3` livecheck filters within their major families.
* Keep `LLVM/LLDB` synced with their official core source and patches.
* `brew livecheck` reports updates; nothing auto-bumps. `Dependabot`
  updates Action pins weekly.
* To build and test a bottle locally, see [docs/build-a-bottle.md](docs/build-a-bottle.md).
* To move Chromium to a new snapshot, see [docs/update-chromium-cask.md](docs/update-chromium-cask.md).

Local checks (the SDK regression needs this checkout tapped as `0xsct/tap`):

```sh
brew style Formula/*.rb Casks/*.rb .github/scripts/*.rb
brew readall --aliases --os=all --arch=all 0xsct/tap
brew ruby .github/scripts/gstreamer_development_test.rb
```

## Limits

Homebrew no longer maintains new Intel macOS bottles and plans to remove
Intel support in or after September 2027. This tap does not extend
Homebrew's own support window.

Chromium builds are development snapshots, not stable Chrome, and do not
auto-update.

## Resources

* [Homebrew taps][01]
* [Create and maintain a tap][02]
* [Formula cookbook][03]
* [Cask cookbook][04]
* [Homebrew support tiers][05]
* [GitHub hosted runners][06]
* [GStreamer SDK downloads][07]
* [Deprecating, Disabling and Removing][10]

## License

The repository's MIT license covers original tap code. Imported Homebrew
material retains its BSD-2-Clause notice under `LICENSES/`.
Each installed package keeps its own upstream software license.

[01]: https://docs.brew.sh/Taps
[02]: https://docs.brew.sh/How-to-Create-and-Maintain-a-Tap
[03]: https://docs.brew.sh/Formula-Cookbook
[04]: https://docs.brew.sh/Cask-Cookbook
[05]: https://docs.brew.sh/Support-Tiers
[06]: https://docs.github.com/en/actions/reference/runners/github-hosted-runners
[07]: https://gstreamer.freedesktop.org/download/#macos
[09]: https://formulae.brew.sh/
[10]: https://docs.brew.sh/Deprecating-Disabling-and-Removing
[11]: https://www.raylib.com/
[12]: https://github.com/ocornut/imgui/
[13]: https://github.com/aseprite/aseprite/releases/tag/v1.3.18.7
[14]: https://github.com/aseprite/skia/releases/tag/m124-08a5439a6b
[15]: https://github.com/aseprite/aseprite/blob/v1.3.18.7/INSTALL.md
