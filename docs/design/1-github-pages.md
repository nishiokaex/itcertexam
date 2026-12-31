# GitHub Pages での公開

Issue: #1

## 概要

`main` にコミットが入るたびに、GitHub Actions で Web 版をビルドし、GitHub Pages で公開する。

公開先: https://nishiokaex.github.io/itcertexam/

PR のプレビュー環境（Cloudflare）は変えない。

## 仕組み

ワークフローは `.github/workflows/deploy-pages.yml`。

| 項目 | 内容 |
|---|---|
| きっかけ | `main` への push（PR のマージを含む）。Actions の画面から手動でも実行できる |
| build | `flutter build web --release` の結果をアップロードする |
| deploy | アップロードした内容を GitHub Pages に公開する |

- ビルド結果はリポジトリにコミットしない（`gh-pages` ブランチは使わない）。
- 公開先は `/itcertexam/` の下なので、`--base-href` を渡す。値は `actions/configure-pages` から取り、コードに固定しない。
- Flutter は開発環境と同じ 3.50.0 に固定する。開発環境を上げるときは、ワークフローも同じ版にする。
- 依存パッケージは `pubspec.lock` のとおりに入れる（`--enforce-lockfile`）。
- GitHub 以外が作った Action（`subosito/flutter-action`）は、コミットのハッシュで固定する。
- 書き込みの権限（`pages`、`id-token`）は、deploy だけに渡す。
- 静的解析とテストは PR の前に手元で実行する決まりなので、ここでは実行しない。

## リポジトリの設定

Settings → Pages → Build and deployment の Source を「GitHub Actions」にする（設定済み）。

## エラー時の動き

ビルドか公開に失敗した場合は、前回公開した内容がそのまま残る。

## テスト観点

- `--base-href /itcertexam/` でビルドし、`/itcertexam/` の下で配信して、アプリと問題データが読み込めること
- マージ後に Actions が成功し、公開先でアプリが開くこと
