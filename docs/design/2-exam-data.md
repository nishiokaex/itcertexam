# 試験データの読込と検証テスト

Issue: #2

## 概要

`client/assets/content/` の JSON から、試験の一覧と、試験ごとの章・節・問題を読み込む。データの形は [data-design.md](../data-design.md) の2章に従う。

- 最初の試験として、AWS 認定クラウドプラクティショナー（`aws-clf-c02`）の4章19節と、各章3問、計12問のサンプル問題を入れる。
- 全試験を対象に、data-design.md 6章の検証項目をテストする。
- 対象外: 画面表示、`multiple` の解答処理、学習データ、選択中の試験。

## 画面・操作

なし。画面からはまだ使わない。

## データ

### ファイル

```
client/assets/content/
├── exams.json
└── aws-clf-c02/
    ├── exam.json
    └── questions.json
```

`pubspec.yaml` の `assets` に `assets/content/` と `assets/content/aws-clf-c02/` を並べる。Flutter はサブフォルダを自動で含めないので、試験を追加したらそのフォルダも足す。

### CLF-C02 の章と節

節の名前と順番は [ui.md](../ui.md) の5章に合わせる。章と節のIDは順番と無関係な英語の固定値で、試験の中で一意にする。

| 章ID | 章 | 配点 | 節ID（順番どおり） |
|---|---|---|---|
| `cloud-concepts` | クラウドの概念 | 24 | `cloud-benefits`, `design-principles`, `migration`, `cloud-economics` |
| `security` | セキュリティとコンプライアンス | 30 | `iam`, `shared-responsibility`, `security-services`, `compliance` |
| `technology` | クラウドテクノロジーとサービス | 34 | `deployment-operations`, `global-infrastructure`, `compute`, `databases`, `networking`, `storage`, `ai-ml-analytics`, `other-services` |
| `billing` | 請求、料金、サポート | 12 | `pricing-models`, `billing-cost-management`, `support-resources` |

### サンプル問題

- 問題ID は `q0001` から `q0012`。各章3問で、`sectionId` はその章の節から選ぶ。
- すべて `single`。選択肢は `a` から `d` の4つで、各選択肢と問題全体に解説を付ける。
- 本文と解説は日本語と英語の両方を入れる。
- `references` には、根拠にした AWS 公式ドキュメント（`https://docs.aws.amazon.com/...`）の URL を入れる。2026-12-07 に、全 URL がリダイレクトなしで HTTP 200 を返すことを確認した。
- 問題はオリジナルで作る。実試験の再現や、流出した問題の転用はしない。

## クラス・Provider の構成

すべて `client/lib/data/` に置く。`fromJson` は手書きで、コード生成は使わない。

| ファイル | 中身 |
|---|---|
| `json_fields.dart` | `readField`、`readList`、`checkSchemaVersion`。必須キーと型を確かめて値を取り出す |
| `localized_text.dart` | `LocalizedText`。言語コードから本文への Map |
| `exam.dart` | `ExamIndex`（exams.json）、`Exam`、`Chapter`、`Section` |
| `question.dart` | `Question`、`Choice`、`QuestionType`（`single`、`multiple`）、`questionsFromJson`（questions.json） |
| `exam_content.dart` | `ExamContent`。`Exam` と、全問題ファイルを結合した `List<Question>` |
| `content_repository.dart` | `ContentRepository` |
| `exam_validator.dart` | データ検証の純関数 |

`contentRepositoryProvider` は `client/lib/providers/content_provider.dart` に手書きの `Provider` として置く。

### LocalizedText

`resolve(lang, fallbackLanguages)` は `lang` の本文を返す。無ければ `fallbackLanguages` を先頭から順に探す。呼び出し側は `fallbackLanguages` に試験の `languages` を渡すので、表示言語の本文が無い試験では `languages` の先頭の言語で表示する（data-design.md 5章）。どの言語も無ければ `StateError` を投げる。データ検証で全言語があることを確かめているので、この状態はデータの誤りである。

### ContentRepository

`AssetBundle` を受け取る。省略すると `rootBundle` を使う。

| メソッド | 動き |
|---|---|
| `loadExamIds()` | `assets/content/exams.json` を読み、試験IDの一覧を返す |
| `loadExam(examId)` | `assets/content/<examId>/exam.json` を読み、`questionFiles` の全ファイルを読んで、ファイルの順に問題を結合した `ExamContent` を返す |

試験固有の値（選択肢の数、章の数など）はコードに書かない。

### データ検証（exam_validator.dart）

どの関数も問題点の一覧（`List<String>`）を返す。空なら合格。

| 関数 | 確かめること |
|---|---|
| `validateExamIndex` | exams.json の試験IDに重複がない |
| `checkUniqueIds` | 章・節・問題のIDが試験の中で、選択肢のIDが問題の中で一意 |
| `checkLanguages` | `languages` が空でなく、その全言語の本文が、試験名・章・節・問題・選択肢・解説のすべてにある。空白だけの本文は無いものとみなす |
| `checkSectionIds` | 問題の `sectionId` が exam.json の節にある |
| `checkAnswerIds` | 正答が1件以上あり、どの正答IDも選択肢にある |
| `checkSingleAnswer` | `single` の問題は正答が1件 |
| `checkReferences` | 参照URLが1件以上あり、すべて host のある `https` の URL |
| `checkChapterWeights` | 章の配点の合計が100 |
| `validateExamContent` | 上の `check*` をすべてまとめて実行する |

配点は出題比率（%）なので、合計100はどの試験にも当てはまるものとして共通の検証に入れた。CLF-C02 の選択肢が4件であることは試験固有なので、テストだけで確かめる。

## エラー時の動き

読み込みで次のどれかに当たると、`FormatException` を投げる。メッセージにはキー名を入れる。

- `schemaVersion` が 1 以外、または無い。
- 必須キーが無い。
- 値の型が違う。例: `weight` が文字列、`languages` に数値が入っている。
- `type` が `single` と `multiple` 以外。
- JSON の最上位がオブジェクトでない。
- exam.json の `id` がフォルダ名と違う。学習データの保存キーは試験IDを含むので、ずれたまま読ませない。

アセットが無い場合は、`AssetBundle` の例外がそのまま伝わる。画面でのエラー表示は、画面を作る Issue で決める。

## テスト観点

テストは `client/test/data/` に置く。

| ファイル | 観点 |
|---|---|
| `localized_text_test.dart` | 指定言語で返す。無ければフォールバック言語の順に返す。どれも無ければ `StateError` |
| `models_test.dart` | 各 `fromJson` の正常系。`schemaVersion` 違い、必須キー欠落（入れ子を含む）、型違い、未知の `type` で、キー名入りの `FormatException` |
| `content_repository_test.dart` | 偽の `AssetBundle` で、複数の問題ファイルの結合、フォルダ名と `id` の不一致、オブジェクトでない JSON |
| `sample_content_test.dart` | 実アセットで、CLF-C02 が4章・19節、章ごとの問題数（問題作成が済んだ章は目標数、他はサンプルの3問）。第2章の節の順番 |
| `content_validation_test.dart` | exams.json の全試験を実アセットから読み、data-design.md 6章の各項目を1項目ずつ検証する。加えて、配点の合計100、exams.json の `id` とフォルダ名と exam.json の `id` の一致、CLF-C02 の選択肢4件 |
| `exam_validator_test.dart` | 正しいデータから1か所だけ壊し、各検証がそれを見つける。検証が何でも通してしまう状態を防ぐ |

試験を追加したら、`client` で `flutter test` を実行する。`content_validation_test.dart` が新しい試験も検証する。
