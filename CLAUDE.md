# itcertexam

IT資格試験を4択問題と解説で学習するFlutterアプリ。最初の対象は AWS 認定クラウドプラクティショナー（CLF-C02）。日本語と英語に対応する。

## 構成

- `client/`: Flutterプロジェクト
- `server/`: 将来用の予約。今は使わない
- `docs/`: 計画と仕様

## 開発プロセス（[docs/process.md](docs/process.md)）

要件定義（GitHub Issue）→ 機能設計（`docs/design/`）→ 実装 → マージレビュー（Pull Request）→ マージ

- 機能開発はこの順で進める。`main` に直接コミットしない。
- PR を作るときは、手元でビルドした Web 版を Cloudflare のプレビュー環境にデプロイし、URL を PR に載せる。
- `main` にマージすると、GitHub Actions が Web 版をビルドして GitHub Pages に公開する（[docs/design/1-github-pages.md](docs/design/1-github-pages.md)）。
- 指摘があれば、設計書とソースコードを一致させて直す。

## 技術上の決まり

- コード生成は `flutter gen-l10n` だけ。`build_runner`、`freezed`、`json_serializable`、`riverpod_generator` などは使わない。
- 状態管理は Riverpod（`flutter_riverpod`、Provider は手書き）。
- パッケージ名と Bundle ID は `com.nashimelon.itcertexam`。
- 試験固有の情報はコードに書かず、データに持つ（他の試験に対応するため）。

## コンテンツの決まり

- 問題はオリジナルで作る。実試験の再現や流出問題集の転用はしない。
- AWSのロゴや類似のマークは使わない。
- アプリ内に「非公式の学習アプリ」という表記は入れない。

## 文書

- [docs/plan.md](docs/plan.md): 全体計画と開発ステップ
- [docs/ui.md](docs/ui.md): UI仕様
- [docs/data-design.md](docs/data-design.md): データ設計

## pstack

このプロジェクトでは pstack プラグインを使える。pstack の手順と上の「開発プロセス」が食い違う場合は、開発プロセスを優先する。
