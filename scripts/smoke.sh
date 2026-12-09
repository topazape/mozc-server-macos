#!/bin/bash
set -euo pipefail
if [[ $# -lt 1 || $# -gt 2 ]]; then
  echo "Usage: $0 OUTPUT_DIRECTORY [LAUNCH_AGENT_TEMPLATE]" >&2
  exit 2
fi
project="$(cd "$(dirname "$0")/.." && pwd -P)"
output=$(cd "$1" && pwd -P)

domain="gui/$(id -u)"
label=org.mozc.inputmethod.Japanese.Converter
bundle="$output/MozcConverter.app"
executable="$bundle/Contents/MacOS/MozcConverter"

if [[ -e "/Library/Input Methods/Mozc.app" ||
      -e "/Library/LaunchAgents/$label.plist" ||
      -e "$HOME/Library/Input Methods/Mozc.app" ||
      -e "$HOME/Library/LaunchAgents/$label.plist" ||
      -e "$HOME/Library/Application Support/Mozc" ]] ||
   launchctl print "$domain/$label" >/dev/null 2>&1; then
  echo "既存の Mozc が見つかりました。クリーンなテスト環境で実行してください。" >&2
  exit 1
fi

launchctl print "$domain" >/dev/null
test -x "$output/ipc_smoke"
file "$executable"
otool -L "$executable"
find "$bundle/Contents" -maxdepth 3 -print

work=$(mktemp -d "${TMPDIR:-/tmp}/mozc-launchd.XXXXXXXX")
registered=false
cleanup() {
  if "$registered"; then
    launchctl bootout "$domain/$label" || return
  fi
  rm -rf -- "$work"
}
trap cleanup EXIT

plist="$work/$label.plist"
cp "${2:-$project/launchd/$label.plist.in}" "$plist"
plutil -replace Program -string "$executable" "$plist"
plutil -lint "$plist"
launchctl bootstrap "$domain" "$plist"
registered=true

"$output/ipc_smoke"
launchctl print "$domain/$label"
launchctl bootout "$domain/$label"
registered=false
if "$output/ipc_smoke"; then
  echo "ジョブ解除後も Mozc IPC に接続できました。" >&2
  exit 1
fi
