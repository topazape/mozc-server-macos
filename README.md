# mozc-server-macos

macOS arm64 向けに、Mozc の変換サーバーを単体でビルド・配布するプロジェクトです。M0 では独立配置と Mach IPC による変換を検証します。

## GitHub Actions でビルド

Actions の **Mozc Server macOS** から **Run workflow** を実行します。SHA 欄が空なら、その時点の upstream `master` を使います。サーバーのビルドと LaunchAgent・IPC 試験が通ると、以下の成果物を取得できます。

- `mozc-server-macos-arm64` にサーバーの tar.gz、`SHA256SUMS`、`build-info.txt` が入ります。アーカイブには LaunchAgent テンプレート、Mozc と辞書のライセンス、Bazel が取得した依存物の通知も同梱します。
- `mozc-ipc-smoke-arm64` に再試験用の `smoke-client.tar.gz` が入ります。

両方の成果物を同じディレクトリに展開してから、次のコマンドでチェックサムを検証し、試験用クライアントをサーバーと同じディレクトリに展開します。

```sh
shasum -a 256 -c SHA256SUMS
tar -xzf mozc-server-macos-arm64.tar.gz
tar -xzf smoke-client.tar.gz -C mozc-server-macos-arm64
```

このリポジトリの `scripts/smoke.sh` に展開先のパスを渡すと、クリーンな macOS のログインセッションで再試験できます。起動・IPC 試験に Xcode や Bazelisk は不要です。

## GitHub Releases への公開

初期状態では手動検証のみが有効です。初回の配布物で同梱ライセンスとダウンロード後の起動を確認し、署名・公証の方式を決めてから、リポジトリ変数 `MOZC_RELEASE_ENABLED` を `true` に設定します。設定後は日次で upstream を確認し、別の macOS ランナーで配布アーカイブをダウンロードして再試験します。再試験に合格した SHA のみ `mozc-<完全 SHA>` タグで公開します。手動公開には `publish` の指定も必要です。公開済みの SHA は定期実行・手動公開でスキップされ、公開なしの手動ビルドで再検証できます。

## ローカルでビルド

Apple Silicon の macOS、フル版 Xcode、Bazelisk、Git、upstream の依存先へのネットワーク接続が必要です。必要な Xcode と Python のバージョンは、対象 SHA の [upstream ビルドガイド](https://github.com/google/mozc/blob/2b9916deb8204f121a91e6ddad7bf88f0567d706/docs/build_mozc_in_osx.md) を参照してください。

```sh
./scripts/build.sh ./m0-output
```

既定 SHA は [`2b9916deb8204f121a91e6ddad7bf88f0567d706`](https://github.com/google/mozc/commit/2b9916deb8204f121a91e6ddad7bf88f0567d706) です。第 2 引数で別の完全 SHA を指定できます。出力先は存在しないディレクトリを指定してください。

スクリプトは一時チェックアウトの `src` で Bazelisk を起動し、upstream のサーバーターゲットをビルドします。別ターゲットとして同じ SHA の IPC 実装を使う検証クライアントもビルドします。このテストのビルドに限り、内部 IPC ライブラリを参照できるよう Bazel の可視性チェックを無効にします。出力には `MozcConverter.app`、`ipc_smoke`、`upstream-sha.txt`、`build-info.txt` とライセンスが含まれます。

## 独立起動と変換の検証

Mozc のシステムインストールがなく、Mozc のプロファイルが存在しないユーザーで、arm64 macOS にログインし、このリポジトリ直下で実行します。upstream と同じ Mach サービス名とプロファイルを使うため、既存の Mozc がある環境での置き換えは行いません。

```sh
./scripts/smoke.sh ./m0-output
```

合格条件は、arm64 の実行ファイルが Qt・外部 dylib・IME 本体なしで、接続時に launchd から起動し、`かんじ → 漢字` を候補として返すことです。`otool -L` では macOS 標準のフレームワークとライブラリへのリンクを確認します。ジョブ解除後に接続が失敗することも確認します。試験で作成された Mozc のユーザープロファイルはテスト環境に残ります。

## 検証状況

[M0 の Actions 実行](https://github.com/topazape/mozc-server-macos/actions/runs/48228304604) で、arm64 の単体ビルド、LaunchAgent での起動、Mach IPC でのかな漢字変換、ジョブ解除を確認済みです。
