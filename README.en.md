# mozc-server-macos

[日本語](README.md)

A standalone Mozc conversion server for Apple Silicon Macs (arm64). Frontends connect to it over Mach IPC.

## Install and upgrade

```sh
brew tap topazape/tap
brew trust --cask topazape/tap/mozc-server-macos
brew install --cask topazape/tap/mozc-server-macos
```

The app is ad hoc signed. Before starting the server, follow the Cask instructions to remove the quarantine attribute manually. If you changed the install location, use the actual path.

```sh
xattr -dr com.apple.quarantine "/Applications/MozcConverter.app"
```

The Cask tracks published releases. Stop Mozc Server before upgrading, then remove the quarantine attribute again before starting it.

```sh
brew update
brew upgrade --cask topazape/tap/mozc-server-macos
```

For manual installation, download the archive and `SHA256SUMS` from the same release. [GitHub Releases](https://github.com/topazape/mozc-server-macos/releases)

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
