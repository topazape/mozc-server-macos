# mozc-server-macos

[日本語](README.md)

A standalone Mozc conversion server for Apple Silicon Macs (arm64). Frontends connect to it over Mach IPC.

## Install with Homebrew

Install the Formula and manage the server with `brew services`. OSS Mozc uses the same service name, so stop any existing Mozc service before registering this one. If you already use the Cask, see “Migrate from the Cask” below.

The app is ad hoc signed. After installing or upgrading, remove the quarantine attribute manually before starting the service. Run `brew services` as your login user. Once registered, the server starts when a frontend connects.

```sh
brew tap topazape/tap
brew trust --formula topazape/tap/mozc-server-macos
brew install --formula topazape/tap/mozc-server-macos
xattr -dr com.apple.quarantine "$(brew --prefix topazape/tap/mozc-server-macos)/MozcConverter.app"
brew services start topazape/tap/mozc-server-macos
```

### Upgrade

```sh
brew services stop topazape/tap/mozc-server-macos
brew update
brew upgrade --formula topazape/tap/mozc-server-macos
xattr -dr com.apple.quarantine "$(brew --prefix topazape/tap/mozc-server-macos)/MozcConverter.app"
brew services start topazape/tap/mozc-server-macos
```

### Uninstall

```sh
brew services stop topazape/tap/mozc-server-macos
brew uninstall --formula topazape/tap/mozc-server-macos
```

Your dictionary and learning data stay on disk.

### Migrate from the Cask

If the Cask's LaunchAgent is registered, stop it first.

```sh
launchctl bootout "gui/$(id -u)/org.mozc.inputmethod.Japanese.Converter"
```

Then uninstall the Cask. If you created a plist manually with the old instructions, remove that file too. Follow the Formula installation steps above.

```sh
brew uninstall --cask topazape/tap/mozc-server-macos
```

### Install from the archive

Each release includes an archive and `SHA256SUMS`. [GitHub Releases](https://github.com/topazape/mozc-server-macos/releases)

After placing the app and removing its quarantine attribute, run the following commands from the extracted archive directory. Adjust `Program` to match the app's location. To uninstall, stop the job with `launchctl bootout` and remove the plist you created and the app.

```sh
sh -e <<'SH'
agent="$HOME/Library/LaunchAgents/com.github.topazape.mozc-server-macos.plist"
test ! -e "$agent" && test ! -L "$agent" || exit 1
mkdir -p "$HOME/Library/LaunchAgents"
cp org.mozc.inputmethod.Japanese.Converter.plist.in "$agent"
plutil -replace Program -string "/Applications/MozcConverter.app/Contents/MacOS/MozcConverter" "$agent"
launchctl bootstrap "gui/$(id -u)" "$agent"
SH
```

## Build

### GitHub Actions

To build a specific upstream commit, open the **Mozc Server macOS** workflow in Actions and select **Run workflow**. Leave the SHA field empty to build upstream `master`.

Once the build and LaunchAgent and IPC tests pass, you can download two artifacts.

- `mozc-server-macos-arm64` contains the server archive, `SHA256SUMS`, and `build-info.txt`. The archive includes the LaunchAgent template and license notices for Mozc, its dictionary, and dependencies fetched by Bazel.
- `mozc-ipc-smoke-arm64` contains `smoke-client.tar.gz`, the test client.

Unzip both Actions artifacts into the same directory, then run the following commands.

```sh
shasum -a 256 -c SHA256SUMS
tar -xzf mozc-server-macos-arm64.tar.gz
tar -xzf smoke-client.tar.gz -C mozc-server-macos-arm64
```

### Build locally

You need an Apple Silicon Mac, full Xcode, Bazelisk, Git, and network access. Check the guide at the target commit for the Xcode and Python requirements. [Upstream build guide](https://github.com/google/mozc/blob/master/docs/build_mozc_in_osx.md)

```sh
./scripts/build.sh ./m0-output
```

Choose an output directory that doesn't exist yet. The default commit is set in [`scripts/build.sh`](scripts/build.sh). To build another commit, pass its full SHA as the second argument.

The script runs Bazelisk from `src` in a temporary checkout and writes `MozcConverter.app`, `ipc_smoke`, `upstream-sha.txt`, `build-info.txt`, and the license notices. It disables Bazel's visibility checks for the test client build only, so the client can use the internal IPC library from the same commit.

## Test startup and conversion

The test uses the upstream Mach service name and user profile location. On an arm64 Mac without a system-wide Mozc installation, log in as a user without a Mozc profile and run the test from the repository root. You can run the test without Xcode or Bazelisk.

```sh
./scripts/smoke.sh ./m0-output
```

If you downloaded the Actions artifacts, pass the extracted `mozc-server-macos-arm64` directory instead.

Check the `otool -L` output for links to macOS system frameworks and libraries only. The server should start on demand through launchd without Qt or the Mozc IME frontend, then return `漢字` as a candidate for `かんじ`. The test also checks that IPC fails after the job is unloaded. Any user profile created during the test stays on disk. [Standalone build and IPC test results](https://github.com/topazape/mozc-server-macos/actions/runs/48228304604)
