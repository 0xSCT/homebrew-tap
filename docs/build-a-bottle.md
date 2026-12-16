# Build a bottle from a formula

A **formula** is a Ruby file that tells Homebrew how to build software from
source. A **bottle** is the compiled result of that formula, packed as
`<name>--<version>.<os_tag>.bottle.tar.gz`, plus a JSON file Homebrew uses to
write the `bottle do` block back into the formula.

This walkthrough builds the `openssl@1.1` bottle on an ARM Mac. Every other
formula in `Formula/` works the same way.

```mermaid
flowchart LR
    rb[Formula/openssl@1.1.rb] -->|brew install --build-bottle| keg[Cellar keg]
    keg -->|brew test| keg
    keg -->|brew bottle --json| out[.bottle.tar.gz + .bottle.json]
    out -->|brew bottle --merge --write| block[bottle do block in .rb]
    out -->|upload| rel[GitHub release asset]
```

## 1. Make the checkout a tap

Homebrew only builds formulae that live in a tap. Link this checkout under the
tap name `0xsct/tap` and trust it:

```sh
mkdir -p "$(brew --repo)/Library/Taps/0xsct"
ln -sfn "$PWD" "$(brew --repo)/Library/Taps/0xsct/homebrew-tap"
brew trust 0xsct/tap
```

Edits in the checkout are now what Homebrew reads. No push is needed.

## 2. Build for bottling

```sh
export HOMEBREW_NO_AUTO_UPDATE=1
brew install --build-bottle 0xsct/tap/openssl@1.1
```

`--build-bottle` builds from source with portable compiler flags (no
`-march=native`) and records that the keg is bottle-ready. It also skips
`post_install`, because a bottle must not contain machine-specific state.
Run it afterwards if you want to use the build:

```sh
brew postinstall 0xsct/tap/openssl@1.1
```

If a dependency is missing, Homebrew installs it first. A dependency without a
bottle for your OS builds from source.

## 3. Test it

```sh
brew test 0xsct/tap/openssl@1.1
```

This runs the formula's `test do` block against the installed keg.

## 4. Create the bottle

Run this in an empty directory; it writes files to the current directory.

```sh
mkdir -p build/bottles && cd build/bottles
brew bottle --json \
  --root-url=https://github.com/0xsct/homebrew-tap/releases/download/openssl@1.1-1.1.1w \
  0xsct/tap/openssl@1.1
```

Output on ARM macOS 27:

```text
openssl@1.1--1.1.1w.arm64_golden_gate.bottle.tar.gz
openssl@1.1--1.1.1w.arm64_golden_gate.bottle.json
```

`--root-url` is where the tarball will be downloaded from. This tap uses one
GitHub release per package version, tagged `<name>-<version>`. The JSON holds
the SHA-256, the OS tag, and the remote filename (`@` URL-encoded as `%40`).
Without `--json`, `brew bottle` only prints the `bottle do` block.

The `.gitignore` already excludes `*.bottle.json` and `*.bottle*.tar.gz` at
the repository root, and all of `build/`.

## 5. Install from the local bottle

Pass an **absolute** path. A relative path like `build/bottles/...` is read as
a tap name and fails.

```sh
brew uninstall --formula 0xsct/tap/openssl@1.1
brew install "$PWD/openssl@1.1--1.1.1w.arm64_golden_gate.bottle.tar.gz"
brew test 0xsct/tap/openssl@1.1
brew info --json=v2 0xsct/tap/openssl@1.1 \
  | jq '.formulae[0].installed[0] | {poured_from_bottle, built_as_bottle}'
```

Both values should be `true`.

## 6. Write the bottle block into the formula (optional)

```sh
brew bottle --merge --write --no-commit ./*.bottle.json
```

This adds or updates the `bottle do` block in `Formula/openssl@1.1.rb`.
Merging several JSON files (for example ARM and Intel) produces one block with
both tags. Only do this once the tarballs are actually published at
`root_url`, or installs will fail to download.

## How this tap does it in CI

Locally you produce a bottle for your Mac only. For publication, CI repeats
steps 2–4 on a native ARM macOS 27 runner and a native Intel macOS 26 runner
(`.github/scripts/tap_ci.rb build-native`). After review, **Actions → brew
pr-pull** uploads both tarballs to the release and commits the merged
`bottle do` block. Do not hand-edit bottle hashes into a PR; let the publisher
write them.

## Clean up

```sh
brew uninstall --formula 0xsct/tap/openssl@1.1
rm -rf "$(brew --prefix)/etc/openssl@1.1"   # config files uninstall keeps
```
