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
| 完了 | `main` にマージする | マージ済みの PR | Issue が閉じている |

指摘があれば、機能設計書やソースコードを修正して、もう一度レビューする。設計と実装は常に一致させる。

マージレビューは、暫定的に人間が行う。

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

手順（仮。ステップ0で実際に確かめる）:

```bash
cd client
flutter build web --release
cf previews deploy build/web --dry-run   # 内容の確認
cf previews deploy build/web
```

- 初回だけ、`npm install --global cf` と `cf auth login` が必要。
- プレビュー名は既定でブランチ名になる。
- URL はコマンドの出力の `preview_urls` から取る。
- デプロイするのは、コミットしてpushした内容と同じものにする。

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
