# 開発プロセス

更新日: 2026-12-07

## 1. 流れ

```mermaid
flowchart LR
  A[1. 要件定義<br>GitHub Issue] --> B[2. 機能設計<br>docs/design/]
  B --> C[3. 実装]
  C --> D[4. マージレビュー<br>Pull Request]
  D -->|指摘あり| E[設計書・ソースを修正]
  E --> D
  D -->|指摘なし| F[マージして完了]
```

## 2. 各工程

| 工程 | 作業 | 成果物 | 次へ進む条件 |
|---|---|---|---|
| 1. 要件定義 | 何を、なぜ作るかを GitHub Issue に登録する | Issue | 完了条件が書かれている |
| 2. 機能設計 | Issue をもとに設計書を書く | `docs/design/xxxx.md` | 実装できる内容になっている |
| 3. 実装 | 設計書に沿って実装し、テストを書く | ソースコード、テスト | 静的解析とテストが通る |
| 4. マージレビュー | Pull Request にプレビューURLを載せ、設計書とソースをレビューする | レビュー指摘 | 指摘がなくなる |
| 完了 | `main` にマージする（Web 版が GitHub Pages に自動で公開される） | マージ済みの PR | Issue が閉じている |

指摘があれば、機能設計書やソースコードを修正して、もう一度レビューする。設計と実装は常に一致させる。

## 3. 運用ルール（仮）

- 1つの Issue につき、ブランチ1つ、設計書1つ、PR1つ。
- ブランチ名: `feature/<Issue番号>-<短い英語名>`（例: `feature/1-project-setup`）
- 設計書のファイル名: `docs/design/<Issue番号>-<短い英語名>.md`
- `main` には直接コミットしない。
- PR の本文に `Closes #<Issue番号>` を書き、マージで Issue を閉じる。
- 実装中に要件が変わったら、先に Issue を更新する。
- 静的解析とテスト: `client` で `flutter analyze` と `flutter test` を実行する。

## 4. プレビュー環境

PR を作るときは、手元で Web 版をビルドして Cloudflare のプレビュー環境にデプロイし、そのURLを PR の本文に載せる。

レビュー指摘でソースを直したら、ビルドとデプロイをやり直し、PR のURLを更新する。

デプロイには `cf` コマンドを使う。閲覧者の制限（Cloudflare Access）はかけない。

### 仕組み（2026-12-07 に確認）

- `cf previews deploy` は Cloudflare Workers の Preview 機能を使う。Preview は同じ Worker の下にブランチごとの環境を作る。本番へのデプロイ（`cf deploy`）とは別のコマンドで、**`cf deploy` は使わない**。
- Worker 名は、`cf` を実行したディレクトリの名前になる（`cloudflare.config.ts` も `package.json` もない場合）。Worker 名を `itcertexam` にするため、ビルド結果を `itcertexam` という名前のディレクトリにコピーして実行する。
- `client/` の中で直接実行すると Worker 名が `client` になるので、しない。
- ブランチ名に `/` が入るので、`--preview-name` で `/` を `-` に直した名前を渡す（ステージング用ディレクトリは git 管理外なので、既定のブランチ名も取れない）。
- URL は `https://<preview名>-itcertexam.<サブドメイン>.workers.dev`。`<サブドメイン>` は、デプロイに使う Cloudflare アカウントの workers.dev サブドメイン。コミットごとの固定URLは出力の `deployment_urls`。

### 手順

初回だけ `npm install --global cf` と、デプロイに使う Cloudflare アカウントでの `cf auth login` が必要。

```bash
cd client
flutter build web --release

NAME=$(git rev-parse --abbrev-ref HEAD | tr '/' '-')   # 例: feature-1-project-setup
STAGE=$(mktemp -d)/itcertexam                          # ディレクトリ名が Worker 名になる
mkdir -p "$STAGE" && cp -R build/web "$STAGE/web"
(cd "$STAGE" && cf previews deploy web --preview-name "$NAME")
```

- `--dry-run` は引数の検証だけで、中身の確認にはならない。
- URL は出力の `preview_urls` から取る。
- デプロイするのは、コミットしてpushした内容と同じものにする。

### 本番に影響しないことの確認

デプロイ前後に、次を確かめる。

```bash
SUBDOMAIN=your-subdomain                         # 使うアカウントの workers.dev サブドメインに置き換える
cf workers list                                  # 他の Worker の updated_on / deployed_on が変わっていない
cf workers get itcertexam                        # deployed_on が null（本番にデプロイされていない）
cf workers deployments list --script-name itcertexam   # deployments が空
curl -s -o /dev/null -w "%{http_code}\n" "https://itcertexam.$SUBDOMAIN.workers.dev/"   # 404（本番URLは何も配信しない）
```

- Preview を作っても、`itcertexam` の `deployed_on` は null、デプロイ履歴は空、本番URLは 404 のままになる。同じアカウントの他の Worker と Pages にも影響しない（2026-12-07 に確認）。
- Cloudflare の本番環境は使わない。Web 版の公開には GitHub Pages を使う（[design/1-github-pages.md](design/1-github-pages.md)）。

## 5. テンプレート（仮）

### Issue

```markdown
## 背景・目的

## 要件
-

## 対象外
-

## 完了条件
- [ ]
```

### 機能設計書

```markdown
# <機能名>

Issue: #<番号>

## 概要
## 画面・操作
## データ
## クラス・Provider の構成
## エラー時の動き
## テスト観点
```

### Pull Request

```markdown
Closes #<番号>

プレビュー: <URL>（コミット <ハッシュ>）

## 変更内容

## 確認したこと
```

## 6. 全体の文書との関係

| 文書 | 内容 |
|---|---|
| [plan.md](plan.md) | 全体計画と開発ステップ |
| [ui.md](ui.md) | UI全体の仕様 |
| [data-design.md](data-design.md) | データ全体の設計 |
| `design/` | 機能ごとの設計 |

機能の設計で全体の仕様が変わる場合は、同じ PR で上の文書も更新する。
