# mozc-server-macos

[English](README.en.md)

Apple Silicon Mac（arm64）向けの Mozc 変換サーバーです。単体で起動し、フロントエンドとは Mach IPC で接続します。

## インストールと更新

```sh
brew tap topazape/tap
brew trust --cask topazape/tap/mozc-server-macos
brew install --cask topazape/tap/mozc-server-macos
```

配布するアプリはアドホック署名のみです。起動前に Cask の案内に従って隔離属性を解除してください。インストール先を変更した場合は実際のパスを指定します。

```sh
xattr -dr com.apple.quarantine "/Applications/MozcConverter.app"
```

Homebrew の Cask は公開済みのリリースに追従します。Mozc Server を停止してから更新し、更新後も起動前に上記の手順で隔離属性を解除してください。

```sh
brew update
brew upgrade --cask topazape/tap/mozc-server-macos
```

手動でインストールする場合は、各リリースのアーカイブと `SHA256SUMS` を使ってください。 [GitHub Releases](https://github.com/topazape/mozc-server-macos/releases)

## LaunchAgent で起動・停止

Homebrew はインストール時に、アプリの配置先に合わせた plist を `~/Library/LaunchAgents` に配置します。同じサービス名を使う既存の OSS Mozc がある場合は、登録前に競合を解消してください。

隔離属性を解除したあと、今のログインセッションで使うには次を実行します。サーバーはフロントエンドからの接続時に起動します。

```sh
launchctl bootstrap "gui/$(id -u)" \
  "$HOME/Library/LaunchAgents/com.github.topazape.mozc-server-macos.plist"
```

停止するには次を実行します。同じセッションで再開するには、上の `bootstrap` を再実行してください。plist が残っていれば次回ログイン時に読み込まれます。

```sh
launchctl bootout "gui/$(id -u)/org.mozc.inputmethod.Japanese.Converter"
```

アンインストール前にジョブを停止してください。Cask を削除すると、Homebrew がアプリと Cask の plist を取り除きます。ユーザーデータは残ります。

```sh
brew uninstall --cask topazape/tap/mozc-server-macos
```

旧 Cask でインストール済みの場合は、ジョブを停止し、自分で登録した旧 plist があれば解除・削除してから `brew reinstall --cask topazape/tap/mozc-server-macos` を実行してください。

### アーカイブからインストールした場合

展開先で、plist がまだないことを確認してから次を実行します。アプリの配置先に合わせて `Program` のパスを変更してください。その後、上の `bootstrap` で登録します。削除時はジョブを停止し、この手順で作成した plist とアプリを取り除きます。

```sh
sh -e <<'SH'
agent="$HOME/Library/LaunchAgents/com.github.topazape.mozc-server-macos.plist"
test ! -e "$agent" && test ! -L "$agent" || exit 1
mkdir -p "$HOME/Library/LaunchAgents"
cp org.mozc.inputmethod.Japanese.Converter.plist.in "$agent"
plutil -replace Program -string "/Applications/MozcConverter.app/Contents/MacOS/MozcConverter" "$agent"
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
