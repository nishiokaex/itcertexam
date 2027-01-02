# データ設計（複数試験対応）

更新日: 2027-01-02

## 1. 方針

- 試験固有の情報（章、節、配点、出題形式、対応言語）はすべて JSON に持つ。Dart のコードに書かない。
- 試験を追加するときは、データの追加だけで済ませる。
- 収録する試験は、AWS 認定クラウドプラクティショナー（`aws-clf-c02`）と AWS 認定ソリューションアーキテクト – アソシエイト（`aws-saa-c03`）。

## 2. コンテンツの構成

```
assets/content/
├── exams.json            # 試験の一覧
├── aws-clf-c02/          # フォルダ名 = 試験ID
│   ├── exam.json         # 章、節、配点
│   └── questions.json    # 問題
└── aws-saa-c03/
    ├── exam.json
    └── questions-*.json  # 問題（章ごとに4ファイル）
```

試験IDには試験コードを含める。試験が改訂されてコードが変わったら、別の試験として追加し、古い試験の学習履歴は残す。

問題ファイルは `exam.json` の `questionFiles` で指定するので、大きくなれば分割できる（SAA-C03 は章ごとに分けている）。

### exams.json

```json
{
  "schemaVersion": 1,
  "exams": [{ "id": "aws-clf-c02" }, { "id": "aws-saa-c03" }]
}
```

### exam.json

```json
{
  "schemaVersion": 1,
  "id": "aws-clf-c02",
  "code": "CLF-C02",
  "vendor": "AWS",
  "title": { "ja": "AWS認定クラウドプラクティショナー", "en": "AWS Certified Cloud Practitioner" },
  "languages": ["ja", "en"],
  "questionFiles": ["questions.json"],
  "chapters": [
    {
      "id": "security",
      "title": { "ja": "セキュリティとコンプライアンス", "en": "Security and Compliance" },
      "weight": 30,
      "sections": [
        { "id": "iam", "title": { "ja": "IAM", "en": "IAM" } },
        { "id": "shared-responsibility", "title": { "ja": "責任共有モデル", "en": "Shared Responsibility Model" } }
      ]
    }
  ]
}
```

- 章番号と節番号（「2.」「2-1」）は配列の順番から表示時に作る。
- 章と節のIDは順番と無関係な固定値にする。並べ替えても学習履歴が壊れない。

### questions.json

```json
{
  "schemaVersion": 1,
  "questions": [
    {
      "id": "q0001",
      "sectionId": "iam",
      "type": "single",
      "question": { "ja": "…", "en": "…" },
      "choices": [
        { "id": "a", "text": { "ja": "…", "en": "…" },
          "explanation": { "ja": "…", "en": "…" } }
      ],
      "answerIds": ["a"],
      "explanation": { "ja": "…", "en": "…" },
      "references": ["https://docs.aws.amazon.com/…"]
    }
  ]
}
```

- 問題IDは試験の中で一意にする。一度使ったIDは別の問題に再利用しない。
- 章は `sectionId` から分かるので、問題には持たせない。
- `type` は `single`（択一）と `multiple`（複数選択）。初版で実装するのは `single` だけ。
- 選択肢の数はコードで4に固定しない。CLF-C02 と SAA-C03 の4件はデータ検証テストで確認する。

## 3. 学習データ

| 範囲 | 項目 |
|---|---|
| 試験ごと | 習熟度、解答履歴、間違えた問題、復習時期、ブックマーク（章バッジは習熟度から決まるので保存しない） |
| アプリ全体 | 選択中の試験、言語、試験日（試験IDごと）、ストリーク。テーマは持たない |

ストリークはアプリ全体で1つにし、独立したキー（`itcertexam.streak`）に持つ。どの試験の演習でも続き、学習履歴を削除しても残る（[design/7-exam-switching.md](design/7-exam-switching.md)）。ジェムは廃止した。

保存キーには試験IDを含める（`itcertexam.progress.aws-clf-c02`）。解答履歴は件数が増えるので、別のキー（`itcertexam.history.aws-clf-c02`）に持つ（[design/3-answer-history.md](design/3-answer-history.md)）。保存データにもバージョン番号を持たせ、形式を変えるときに移行できるようにする。形式は [design/5-study-history-progress.md](design/5-study-history-progress.md)。選択中の試験、言語、試験日は、学習データとは別の設定ドキュメント（キー `itcertexam.settings`、バージョン番号つき）に持ち、学習履歴を削除しても残す（[design/7-profile-tab.md](design/7-profile-tab.md)）。

将来、有料層の模擬試験の結果と分析を足せるよう、項目の追加は版を上げて行う（ui.md 8章のマネタイズ方針。実装はしない）。

## 4. アプリ側の構造

| 層 | 役割 |
|---|---|
| `ContentRepository` | 試験一覧と、指定した試験の章・節・問題を読む |
| `ProgressRepository` | 試験IDを指定して学習データを読み書きする |
| `selectedExamIdProvider` | 選択中の試験ID |
| 画面用の Provider | 選択中の試験に追従して内容と進捗を作り直す |

- 画面は章と節の件数を固定せず、データから組み立てる。
- UI文言（ARB）に試験名やベンダー名を書かない。

## 5. 画面

- 試験が1つの間は、切り替えのUIを表示しない。
- 2つ以上になったら、ホームのヘッダーに試験名を出し、タップで開く試験選択画面で切り替える。初めて使う人には、起動時にも試験選択画面を出す（[design/7-exam-switching.md](design/7-exam-switching.md)）。
- 表示言語の本文がない試験では、`languages` の先頭の言語で表示する。

## 6. 試験を追加する手順

1. `assets/content/<試験ID>/` に `exam.json` と問題ファイルを作る。
2. `exams.json` に試験IDを追加する。
3. `pubspec.yaml` の `assets` にフォルダを追加する（Flutter はサブフォルダを自動で含めない）。
4. データ検証テストを実行する。

データ検証テストは全試験を対象にする: IDの重複なし、`languages` の全言語がある、節IDが存在する、正答IDが選択肢に存在する、`single` は正答が1件、参照URLがある、章の配点の合計が100。
