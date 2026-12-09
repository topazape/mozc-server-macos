# mozc-server-macos

Apple Silicon Mac（arm64）向けの Mozc 変換サーバーです。単体で起動し、フロントエンドとは Mach IPC で接続します。

## Homebrew でインストール

```sh
brew tap topazape/tap
brew trust --cask topazape/tap/mozc-server-macos
brew install --cask topazape/tap/mozc-server-macos
```

配布するアプリはアドホック署名のみです。起動前に Cask の案内に従って隔離属性を解除してください。インストール先を変更した場合は実際のパスを指定します。

```sh
xattr -dr com.apple.quarantine "/Applications/MozcConverter.app"
```

アーカイブと SHA-256 は [GitHub Releases](https://github.com/topazape/mozc-server-macos/releases) でも取得できます。

## ビルド

### GitHub Actions

Actions の「Mozc Server macOS」で「Run workflow」を実行します。SHA 欄が空なら upstream の `master` を使います。ビルドと LaunchAgent・IPC 試験に合格すると、次の成果物を取得できます。

- `mozc-server-macos-arm64` にサーバーのアーカイブ、`SHA256SUMS`、`build-info.txt` が入ります。アーカイブには LaunchAgent テンプレートと Mozc、辞書、Bazel が取得した依存物のライセンス情報を同梱しています。
- `mozc-ipc-smoke-arm64` に検証クライアントの `smoke-client.tar.gz` が入ります。

両方の成果物を同じディレクトリに展開し、以下を実行します。

```sh
shasum -a 256 -c SHA256SUMS
tar -xzf mozc-server-macos-arm64.tar.gz
tar -xzf smoke-client.tar.gz -C mozc-server-macos-arm64
```

### ローカルでビルド

Apple Silicon Mac、フル版 Xcode、Bazelisk、Git、upstream の依存先への接続が必要です。Xcode と Python の要件はビルドする SHA のガイドを参照してください。 [upstream ビルドガイド](https://github.com/google/mozc/blob/2b9916deb8204f121a91e6ddad7bf88f0567d706/docs/build_mozc_in_osx.md)

```sh
./scripts/build.sh ./m0-output
```

既定 SHA は [`2b9916deb8204f121a91e6ddad7bf88f0567d706`](https://github.com/google/mozc/commit/2b9916deb8204f121a91e6ddad7bf88f0567d706) です。第 2 引数で別の完全 SHA を指定できます。出力先には未作成のディレクトリを指定してください。

一時チェックアウトの `src` で Bazelisk を実行し、`MozcConverter.app`、`ipc_smoke`、`upstream-sha.txt`、`build-info.txt`、ライセンスを出力します。同じ SHA の内部 IPC ライブラリを参照するため、クライアントのビルド時だけ Bazel の可視性チェックを無効にします。

## 起動・変換の検証

試験では upstream と同じ Mach サービス名とプロファイルを使います。Mozc のシステムインストールがない arm64 Mac に、Mozc のプロファイルがないユーザーでログインし、リポジトリのルートから実行してください。Xcode と Bazelisk は不要です。

```sh
./scripts/smoke.sh ./m0-output
```

Actions の成果物を使う場合は、引数を展開先の `mozc-server-macos-arm64` に変更してください。

`otool -L` でリンク先が macOS 標準のフレームワークとライブラリだけであることを確認します。Qt や IME 本体なしで IPC 接続時に launchd から起動し、`かんじ → 漢字` を候補として返せば合格です。ジョブ解除後は接続できないことも確認します。試験で作成したプロファイルは残ります。 [単体ビルドと IPC の検証結果](https://github.com/topazape/mozc-server-macos/actions/runs/48228304604)

## 公開

定期公開は初期状態では無効です。ライセンスとダウンロード後の起動を確認し、署名・公証の方式を決めてから、リポジトリ変数 `MOZC_RELEASE_ENABLED` を `true` にします。

有効にすると日次で upstream を確認し、別の macOS ランナーで配布アーカイブを取得して再試験します。合格した成果物だけを `mozc-<完全 SHA>` タグで公開します。手動公開では `publish` も指定してください。公開済み SHA は定期実行と手動公開でスキップされます。手動ビルドで公開せずに再検証できます。
