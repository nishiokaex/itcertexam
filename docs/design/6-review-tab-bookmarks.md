# 復習タブとブックマーク

Issue: #6

## 概要

間違えた問題と、復習時期になった節の問題を復習タブから解けるようにする。問題をブックマークし、復習タブから解く。ホームの復習時期マークと「続きから」の「＋復習N問」は、このタブと同じ集計を使う。

- 対象: 復習タブの画面、復習の演習（#4 の演習の再利用）、ブックマークの付け外しと保存、連続正解で一覧から外すルール、学習履歴の削除との関係。
- 対象外: 課金、ジェム（廃止済み）、模擬試験、分析、サーバー同期、複数選択問題。

## オーナーの決定（2026-12-08）

1. 画面: 上に「間違えた問題」「復習時期の節」の2区分、下にブックマークの一覧。配色は [ui.md](../ui.md) 2章（復習は黄、完了は緑、操作は青）。ホーム、プロフィールの見た目にそろえる。
2. 一覧から外す条件: 連続2回正解。間違えたら連続正解の回数は0に戻る。
3. 復習の問題は #5 の定義（間違えたままの問題と、復習時期の節の問題）。ホームの数はタブと同じ集計。
4. ブックマークは問題単位。問題画面と解説画面から付け外し。復習タブから解く。保存は #5・#7 の仕組み（`shared_preferences`、試験IDごと、バージョン番号つき）。
5. 復習の演習は #4 の演習の仕組みを再利用する。
6. 課金、ジェム、模擬試験、分析は対象外。

## 仮決め（オーナー確認事項。変える場所を右に書く）

| 項目 | 決定 | 変える場所 |
|---|---|---|
| 履歴の削除とブックマーク | 学習履歴の削除でブックマークも消す。確認ダイアログの文言に含める。ブックマークは学習データ（`ExamProgress`）の一部 | `ProgressNotifier.clear`、`ExamProgress` |
| 復習の演習の記録 | 連続正解の回数とストリークを更新する。習熟度は変えない（[4-review-streak-due.md](4-review-streak-due.md) で変更） | `ProgressRules.recordReview` |
| 節の演習での連続正解 | 節の演習の解答も連続正解に数える（正解で+1、不正解で0）。#5 では1回の正解で外れていたが、決定2に合わせ2回にそろえる | `ProgressRules.applyAnswers` |
| 復習時期の節が解消する時期 | その節の演習か、「復習時期の節」の演習で、その節の正答率が基準以上になったとき（[4-review-streak-due.md](4-review-streak-due.md) で変更） | `ProgressRules.recordPractice`、`recordDueReview` |
| 2区分の件数 | 「間違えた問題」と「復習時期の節」は重なる問題がありえる。区分ごとの件数は重ねて数え、上の合計だけ重複なしで数える。合計がホームの「＋復習N問」と一致する | `ProgressRules.reviewQuestionIds` |
| 1回の問題数 | 区分ごとに、シャッフルして最大10問（`practiceQuestionLimit`） | `startPractice` |
| ブックマークの旗の色 | 付いているときは青（操作色）。黄は復習の意味に使うので使わない | `BookmarkButton` |

## データ

### 保存形式（版2）

`itcertexam.progress.<試験ID>`（#5 と同じキー）の JSON を版2に上げる。

```json
{
  "version": 2,
  "sections": { "iam": { "mastery": 2, "reviewFrom": "2026-12-08" } },
  "wrongStreaks": { "q0003": 0, "q0007": 1 },
  "bookmarkedQuestionIds": ["q0001"],
  "streak": { "count": 3, "lastDay": "2026-12-08" }
}
```

- `wrongStreaks`: 間違えたままの問題のID → 直近の連続正解の回数（0か1）。2に達したらキーごと消す。
- `bookmarkedQuestionIds`: ブックマークした問題のID。試験データに無いIDは、表示では無視し、保存データには残す。
- 版1（`wrongQuestionIds` の配列）は、`ProgressCodec.decode` が各IDを回数0として読み替える。版1より新しい版、壊れた JSON、範囲外の値は、これまでどおり未学習として扱い、投げない。

### 型

```dart
class ExamProgress {
  Map<String, SectionRecord> sections;
  Map<String, int> wrongStreaks;         // 旧 wrongQuestionIds。キーの集合が「間違えたままの問題」
  Set<String> bookmarkedQuestionIds;
  StreakRecord streak;
  Set<String> get wrongQuestionIds => wrongStreaks.keys.toSet();
}
```

`ProgressRules` に足すもの。値と判定は1か所に集める。

| 名前 | 中身 |
|---|---|
| `wrongClearStreak = 2` | 一覧から外れる連続正解の回数 |
| `applyAnswers(wrongStreaks, answers)` | 不正解は0にして追加。正解で一覧にある問題は+1、2になったら外す。節の演習と復習の演習の両方が使う |
| `recordReview(progress, answers:, today:)` | `applyAnswers` とストリークを反映した新しい `ExamProgress`（習熟度、基準日は変えない） |
| `recordDueReview(progress, answers:, today:)` | `recordReview` に加えて、合格した節の基準日を今日にする |
| `wrongQuestions(progress, questions)`、`dueQuestions(progress, questions, today)` | 単一選択だけ。2区分の問題 |
| `reviewQuestionIds(progress, questions, today)` | 上の2つの和集合。`reviewQuestionCount` はこの件数（ホームとタブが同じ関数を使う） |
| `toggleBookmark(progress, questionId)` | 付け外し |

`recordPractice` は、間違えた問題の更新を `applyAnswers` に置き換える。

## 演習の再利用

`PracticeRequest` の `sectionId` を、値として等しい `PracticeTarget`（sealed class）に置き換える。

| `PracticeTarget` | 出す問題 | 結果の記録 |
|---|---|---|
| `SectionTarget(sectionId)` | 節の単一選択問題 | `recordPractice`（#5 のまま） |
| `WrongTarget` | 間違えたままの問題 | `recordReview` |
| `DueTarget` | 復習時期の節の問題（節ごとにまとめて選ぶ） | `recordDueReview` |
| `BookmarkTarget(questionId?)` | ブックマークした問題。`questionId` があればその1問だけ | `recordReview` |

- `startPractice` は、問題の集まりを受けて、シャッフル、先頭10問、選択肢のシャッフルをする関数に分ける。節の絞り込みは `SectionTarget` の呼び出し側で行う。0問なら null（これまでどおり「準備中」の表示）。
- 出題、解説、結果、日英切り替え、IDでの判定は #4 のまま。結果の「もう一度」は同じ対象を新しい種で始める。下のボタンの「ホームへ戻る」は、復習の演習では「復習へ戻る」にする。
- 上部バーに、閉じると日英切り替えの間にブックマークの旗（44×44以上）を置く。出題中と解説中に出し、結果には出さない。タップで付け外しして、すぐ保存する。

## 画面（復習タブ、幅390）

上から次の順。白基調のフラット、細い境界線、入れ子のカードなし、文字16/14/12、タップ領域44以上、左右16の余白（ホーム、プロフィールと同じ）。

1. 見出し「復習」と、合計「復習する問題 N問」（重複なし。ホームの数と一致）。
2. 区分2つ。各行は、黄の淡色の丸にアイコン、タイトル、件数、青の「解く」ボタン。0問なら件数に「なし」を出してボタンを押せなくする。
   - 「間違えた問題」: 連続2回正解するまで残る、と1行で説明。
   - 「復習時期の節」: 節ごとに、基準を満たすと解消する、と1行で説明。
3. 見出し「ブックマーク（n）」。n≥1 なら右に「まとめて解く」（青の文字ボタン）。各行は問題文（表示言語、2行まで）、節名、右に旗（外す）。行のタップでその1問を解く。0件なら「問題画面の旗で、あとで解きたい問題を保存できます」と出す。

空の状態: 合計0問、2区分は「なし」で押せない、ブックマークは案内文。全体が縦にスクロールし、幅390で横にはみ出さない。

## クラス・Provider の構成

| ファイル | 中身 |
|---|---|
| `lib/progress/exam_progress.dart`、`progress_codec.dart` | 上の型と版2、版1の読み替え |
| `lib/progress/progress_rules.dart` | 上の表の関数。`snapshot` の復習件数は `reviewQuestionIds` から |
| `lib/practice/practice_session.dart` | `PracticeTarget`、問題の集まりから始める関数 |
| `lib/providers/progress_provider.dart` | `ProgressNotifier.toggleBookmark`、`recordReview`。`clear()` はブックマークも消す |
| `lib/providers/practice_provider.dart` | `PracticeRequest = ({PracticeTarget target, int seed})`。`next()` で対象に応じて記録を選ぶ |
| `lib/providers/review_provider.dart` | `reviewModelProvider`（2区分の問題数、合計、ブックマークの問題と節名。`progressProvider`、`examContentProvider`、`clockProvider` から） |
| `lib/screens/review_screen.dart`、`lib/widgets/review/` | 復習タブ |
| `lib/widgets/practice/bookmark_button.dart` | 旗のボタン |
| `lib/screens/practice_screen.dart` | 対象を受ける。「復習へ戻る」 |
| `lib/widgets/profile/settings_section.dart` | 削除ダイアログの文言にブックマークを足す |
| `lib/l10n/*.arb` | 日英の文言 |

`ProgressNotifier` の更新は #5 と同じく、メモリ上の状態を先に更新し、そのあと保存する。保存に失敗しても画面は止めず、次の保存で書き直す。

## エラー時の動き

- 保存データが無い、壊れている、新しすぎる版: 未学習として始める（ブックマークも空）。
- 保存に失敗: 画面は進める。メモリ上の記録は残り、次の保存で書き直す。
- ブックマークや間違えた問題のIDが試験データに無い: 表示と件数から外し、保存データには残す。
- 対象の問題が0問（演習の途中で履歴を削除した、など）: 「復習する問題はありません」の表示。

## テスト観点

- `progress_rules_test.dart`: 連続2回正解で外れる、1回では残る、間違えると0に戻る（1回正解のあとに不正解、そのあと2回正解で外れる）、節の演習の正解も数える、`recordReview` がストリークを続け、習熟度と基準日を変えない、復習時期の節の問題が出る（前日、当日）、2区分の和集合の件数、ブックマークの付け外し。
- `progress_codec_test.dart`: 版2の往復、版1からの読み替え、新しすぎる版、壊れた JSON、`wrongStreaks` の値が範囲外。
- `progress_store_test.dart`、`progress_provider_test.dart`: ブックマークが再起動後に残る（新しい `ProviderContainer`）、試験IDごとに分かれる、履歴の削除でブックマークも消える、保存失敗。
- `practice_provider_test.dart`: 各 `PracticeTarget` の出題と記録、復習の演習で習熟度が変わらない、1問のブックマーク演習。
- `review_screen_test.dart`（ウィジェット）: 空の状態、問題がある状態、ホームの「＋復習N問」とタブの合計の一致（同じデータでホームとタブを開く）、区分から演習を開始して結果まで、ブックマークの付け外し（問題画面、解説画面、タブ）、タップ領域44以上、幅390のはみ出し、日英。
- ゴールデン（`test/review/goldens/`、幅390、日英）: 空の状態、問題がある状態。
- 設定画面のテスト: 削除ダイアログの文言にブックマークが含まれる。
