# mozc-server-macos

macOS arm64 向けに、Mozc の変換サーバーを単体でビルド・配布するプロジェクトです。M0 では独立配置と Mach IPC による変換を検証します。

## GitHub Actions でビルド

Actions の **M0 macOS** から **Run workflow** を実行します。SHA の入力欄を空欄にするとスクリプトの既定 SHA を使います。成果物 `mozc-server-m0-arm64` をダウンロード・展開し、このリポジトリのルートから `tar -xzf mozc-server-m0-arm64.tar.gz` を実行すると `m0-output` が得られます。

ランナーで GUI ドメインを確認できた場合は、同じジョブで IPC テストまで実行します。GUI ドメインを使えない場合は、ジョブのサマリーに出る案内に沿って、クリーンな macOS ユーザーのログインセッションで「独立起動と変換の検証」を実行します。この試験に Xcode や Bazelisk は不要です。

## ローカルでビルド

Apple Silicon の macOS、フル版 Xcode、Bazelisk、Git、upstream の依存先へのネットワーク接続が必要です。必要な Xcode と Python のバージョンは、対象 SHA の [upstream ビルドガイド](https://github.com/google/mozc/blob/2b9916deb8204f121a91e6ddad7bf88f0567d706/docs/build_mozc_in_osx.md) を参照してください。

```sh
./scripts/build.sh ./m0-output
```

既定 SHA は [`2b9916deb8204f121a91e6ddad7bf88f0567d706`](https://github.com/google/mozc/commit/2b9916deb8204f121a91e6ddad7bf88f0567d706) です。第 2 引数で別の完全 SHA を指定できます。出力先は存在しないディレクトリを指定してください。

スクリプトは一時チェックアウトの `src` で Bazelisk を起動し、upstream のサーバーターゲットをビルドします。別ターゲットとして同じ SHA の IPC 実装を使う検証クライアントもビルドします。このテストのビルドに限り、内部 IPC ライブラリを参照できるよう Bazel の可視性チェックを無効にします。出力は `MozcConverter.app`、`ipc_smoke`、`upstream-sha.txt` です。

## 独立起動と変換の検証

Mozc のシステムインストールがなく、Mozc のプロファイルが存在しないユーザーで、arm64 macOS にログインし、このリポジトリ直下で実行します。upstream と同じ Mach サービス名とプロファイルを使うため、既存の Mozc がある環境での置き換えは行いません。

```sh
./scripts/smoke.sh ./m0-output
```

合格条件は、arm64 の実行ファイルが Qt・外部 dylib・IME 本体なしで、接続時に launchd から起動し、`かんじ → 漢字` を候補として返すことです。`otool -L` では macOS 標準のフレームワークとライブラリへのリンクを確認します。ジョブ解除後に接続が失敗することも確認します。試験で作成された Mozc のユーザープロファイルはテスト環境に残ります。

## 検証状況

- 開発機に以前インストールされていた OSS Mozc の arm64 バイナリに対する `otool -L` では macOS 標準ライブラリへのリンクのみを確認しました。
- 開発機で有効なのは Command Line Tools で、Bazelisk も見つかりません。固定 SHA のビルドと IPC 変換の結果は Actions で確認します。
