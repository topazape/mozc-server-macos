#!/bin/bash
set -euo pipefail

readonly default_sha=2b9916deb8204f121a91e6ddad7bf88f0567d706
if [[ $# -lt 1 || $# -gt 2 ]]; then
  echo "Usage: $0 NEW_OUTPUT_DIRECTORY [UPSTREAM_SHA]" >&2
  exit 2
fi
sha=${2:-$default_sha}
if [[ ! $sha =~ ^[0-9a-f]{40}$ || -e $1 || -L $1 ]]; then
  echo "Specify a full lowercase commit SHA and an output directory that does not exist." >&2
  exit 2
fi
output="$(cd "$(dirname "$1")" && pwd -P)/$(basename "$1")"
project="$(cd "$(dirname "$0")/.." && pwd -P)"
if [[ $(uname -s) != Darwin || $(uname -m) != arm64 ]]; then
  echo "Run this script on macOS arm64." >&2
  exit 1
fi
if ! xcodebuild -version >/dev/null; then
  echo "Select a full Xcode installation, for example with DEVELOPER_DIR." >&2
  exit 1
fi
if ! command -v bazelisk >/dev/null; then
  echo "Bazelisk is required." >&2
  exit 1
fi

work=$(mktemp -d "${TMPDIR:-/tmp}/mozc-server-m0.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
git init -q "$work/upstream"
git -C "$work/upstream" fetch --depth=1 https://github.com/google/mozc.git "$sha"
git -C "$work/upstream" checkout -q --detach FETCH_HEAD
test "$(git -C "$work/upstream" rev-parse HEAD)" = "$sha"
cd "$work/upstream/src"

bazel=(bazelisk --batch "--output_user_root=$work/bazel")
flags=(--macos_cpus=arm64 --config=release_build)
"${bazel[@]}" build "${flags[@]}" //server:mozc_server_macos

# Extract the archive before another target can change the bazel-bin symlink.
ditto -x -k bazel-bin/server/mozc_server_macos.zip "$work/bundle"
app="$work/bundle/MozcConverter.app"
executable="$app/Contents/MacOS/MozcConverter"
test -x "$executable"
test "$(lipo -archs "$executable")" = arm64

# Add the test as a new package without editing any tracked upstream files.
mkdir m0_ipc_smoke
cp "$project/tests/ipc_smoke.cc" m0_ipc_smoke/
cp "$project/tests/BUILD.bazel" m0_ipc_smoke/
"${bazel[@]}" build "${flags[@]}" --check_visibility=false //m0_ipc_smoke:ipc_smoke
git diff --exit-code HEAD --

mkdir "$output"
ditto "$app" "$output/MozcConverter.app"
cp bazel-bin/m0_ipc_smoke/ipc_smoke "$output/ipc_smoke"
printf '%s\n' "$sha" > "$output/upstream-sha.txt"
