# mozc-server-macos

[English](README.en.md)

Apple Silicon Mac（arm64）向けの Mozc 変換サーバーです。単体で起動し、フロントエンドとは Mach IPC で接続します。

## Homebrew でインストール

Formula でインストールし、`brew services` で起動・停止します。既存の OSS Mozc は同じサービス名を使います。既存の Mozc を停止してから登録してください。Cask を使っている場合は「Cask から移行」を参照してください。

アプリはアドホック署名のみです。インストール時と更新時は起動前に隔離属性を手動で解除します。`brew services` はログインユーザーで実行してください。登録後は、フロントエンドが接続するとサーバーが起動します。

```sh
brew tap topazape/tap
brew trust --formula topazape/tap/mozc-server-macos
brew install --formula topazape/tap/mozc-server-macos
xattr -dr com.apple.quarantine "$(brew --prefix topazape/tap/mozc-server-macos)/MozcConverter.app"
brew services start topazape/tap/mozc-server-macos
```

### 更新

```sh
brew services stop topazape/tap/mozc-server-macos
brew update
brew upgrade --formula topazape/tap/mozc-server-macos
xattr -dr com.apple.quarantine "$(brew --prefix topazape/tap/mozc-server-macos)/MozcConverter.app"
brew services start topazape/tap/mozc-server-macos
```

### アンインストール

```sh
brew services stop topazape/tap/mozc-server-macos
brew uninstall --formula topazape/tap/mozc-server-macos
```

ユーザー辞書や学習データは残ります。

### Cask から移行

Cask の LaunchAgent が登録済みなら、先に停止します。

```sh
launchctl bootout "gui/$(id -u)/org.mozc.inputmethod.Japanese.Converter"
```

次に Cask を削除します。以前の手順で plist を手動作成した場合は、そのファイルも削除してください。その後、上の Formula の手順でインストールします。

```sh
brew uninstall --cask topazape/tap/mozc-server-macos
```

### アーカイブからインストール

各リリースにアーカイブと `SHA256SUMS` があります。 [GitHub Releases](https://github.com/topazape/mozc-server-macos/releases)

アプリを配置して隔離属性を解除したあと、配布アーカイブの展開先で以下を実行します。アプリの配置先に合わせて `Program` のパスを指定してください。削除時は `launchctl bootout` でジョブを停止し、この手順で作成した plist とアプリを削除します。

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

## ビルド

### GitHub Actions

指定した upstream コミットをビルドするには、Actions の「Mozc Server macOS」で「Run workflow」を実行します。SHA 欄が空なら upstream の `master` を使います。

ビルドと LaunchAgent・IPC 試験に合格すると、次の成果物を取得できます。

- `mozc-server-macos-arm64` にサーバーのアーカイブ、`SHA256SUMS`、`build-info.txt` が入ります。アーカイブには LaunchAgent テンプレートと、Mozc、辞書、Bazel が取得した依存物のライセンス情報を同梱しています。
- `mozc-ipc-smoke-arm64` に検証クライアントの `smoke-client.tar.gz` が入ります。

両方の成果物を同じディレクトリに展開し、以下を実行します。

```sh
shasum -a 256 -c SHA256SUMS
tar -xzf mozc-server-macos-arm64.tar.gz
tar -xzf smoke-client.tar.gz -C mozc-server-macos-arm64
```

### ローカルでビルド

Apple Silicon Mac、フル版 Xcode、Bazelisk、Git、ネットワーク接続が必要です。Xcode と Python の要件は、対象コミットにあるガイドを参照してください。 [upstream ビルドガイド](https://github.com/google/mozc/blob/master/docs/build_mozc_in_osx.md)

```sh
./scripts/build.sh ./m0-output
```

出力先には未作成のディレクトリを指定してください。既定のコミットは [`scripts/build.sh`](scripts/build.sh) にあり、第 2 引数で別の完全 SHA を指定できます。

一時チェックアウトの `src` で Bazelisk を実行し、`MozcConverter.app`、`ipc_smoke`、`upstream-sha.txt`、`build-info.txt`、ライセンスを出力します。同じ SHA の内部 IPC ライブラリを参照するため、クライアントのビルド時だけ Bazel の可視性チェックを無効にします。

## 起動・変換の検証

試験では upstream と同じ Mach サービス名とプロファイルを使います。Mozc のシステムインストールがない arm64 Mac に、Mozc のプロファイルがないユーザーでログインし、リポジトリのルートから実行してください。Xcode と Bazelisk は不要です。

```sh
./scripts/smoke.sh ./m0-output
```

Actions の成果物を使う場合は、引数を展開先の `mozc-server-macos-arm64` に変更してください。

`otool -L` でリンク先が macOS 標準のフレームワークとライブラリだけであることを確認します。Qt や IME 本体なしで IPC 接続時に launchd から起動し、`かんじ → 漢字` を候補として返せば合格です。ジョブ解除後は接続できないことも確認します。試験で作成したプロファイルは残ります。 [単体ビルドと IPC の検証結果](https://github.com/topazape/mozc-server-macos/actions/runs/48228304604)
