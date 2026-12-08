# 節の演習、解説、結果画面

Issue: #4

## 概要

ホームの節ノードをタップすると、その節の問題を1問ずつ解く。1問ごとに正誤と解説を見せ、最後に正答率と解答の見直しを出す。

- 対象: 演習・解説・結果の3画面（1つのルート）、節ノードと「続きから」からの遷移、問題画面での日英切り替え。
- 対象外: 学習履歴の保存（この Issue では習熟度、復習時期、ストリークは更新しない。#5 で、結果画面に着いたときに記録する。[5-study-history-progress.md](5-study-history-progress.md)）、模擬試験、複数選択問題、ブックマーク。
- 以下の「仮決め」は Issue の未決事項への仮の答え。オーナーが変えられるよう、変更箇所を各項に書く。

## 仮決め

| 項目 | 決定 | 理由 | 変える場所 |
|---|---|---|---|
| 不正解の色 | 赤 `#DC2626`（淡色 `#FEE2E2`）。不正解だけに使う | ui.md 9章の仮「赤を不正解だけに使う」に従う。白地で本文用の4.5:1を超える。炎のオレンジ `#EA580C` とは色相が離れ、復習の黄とも混ざらない。色だけに頼らず、×アイコンと「不正解」の文言も出す | `AppColors.incorrect` / `incorrectTint` |
| 画面デザイン | 白基調のフラット。選択肢は角丸と細い境界線の行（高さ56以上）。正解は緑、不正解は赤、操作ボタンは青。下に「次へ」を固定 | ui.md 2章とホームの見た目に合わせる | `lib/widgets/practice/` |
| 1回の問題数 | 節の問題をシャッフルして最大10問。節の問題が10問に満たなければ全問を1回ずつ（水増しや繰り返しはしない）。問題が0問の節は「準備中」を出す | 1回を数分で終える長さ。10問を超える節は、毎回違う10問が当たる | `practiceQuestionLimit`（`lib/practice/practice_session.dart`） |

## 画面・操作

画面は `PracticeScreen` 1つ。状態に応じて本文を切り替え、上部バー（閉じる、進捗、言語切り替え）は共通。

| 状態 | 本文 |
|---|---|
| 出題 | 問題文（16、太字）と選択肢の行。選択肢をタップした時点で解答が確定する。下には押せない「次へ」を置く |
| 解説 | 同じ画面のまま、選択肢の行を正誤で色分けし、正誤の帯、問題の解説、各選択肢の解説を出す。下に「次へ」（最後の問題は「結果を見る」） |
| 結果 | 正答率（大きく）、「N問中M問正解」、解答の見直し、「もう一度」「ホームへ戻る」 |

- 上部バー: 左に閉じる（44×44）、中央に「3 / 10」と進捗バー（解答済みの割合、結果では「10 / 10」）、右に日英切り替え。確認ダイアログは出さない（保存するものがないため）。読み込み中、失敗、準備中は閉じるだけ置く。
- 下のボタン: 出題中は押せない「次へ」。解説の「次へ」と同じ位置に置き、下の領域の高さを変えない（高さが変わると、「次へ」の連打が次の問題の選択肢に当たり、読む前に解答してしまう。`double_tap_next_test.dart`）。解説は「次へ」か「結果を見る」、結果は「ホームへ戻る」と「もう一度」を横に並べて固定する。本文だけがスクロールし、次の問題と結果は先頭から表示する。
- 選択肢: 左に表示位置の記号（A〜D）。記号は表示位置から振るので、シャッフルで変わる。出題中の枠は区切り線より濃い灰色（`AppColors.choiceBorder` `#D1D5DB`）。
- 解説の色: 選んだ行が正解なら緑の枠と淡い緑地に✓、不正解なら赤の枠と淡い赤地に×。不正解のときは正解の行も緑で示す。他の行は灰色の枠のまま。正誤の帯は淡い緑か赤の地に✓か×と「正解」「不正解」。文字は本文の色にする（緑 `#16A34A` は白地でも4.5:1に届かないため、色は枠とアイコンだけに使う）。
- 見直し: 問題ごとに1行（番号、✓か×、問題文）。タップで開き、あなたの答え、正解、解説を出す。入れ子のカードは使わず、区切り線で分ける。
- 言語切り替え: もう一方の言語の名前（「English」「日本語」）を出すボタン。アプリの表示言語（`localeProvider`）をその場で変える。演習の状態は言語を持たないので、切り替えても解答済みの選択、選択肢の順、進み具合はそのまま。
- 閉じる / ホームへ戻る: ルートを閉じる。「もう一度」: 新しい種で同じ節を最初から始める（ルートを置き換える）。
- 節ノードは、ロック中はタップしても何も起きない。学習可能・おすすめ・習熟度3の節から始められる。「続きから」カードも、おすすめの節の演習を始める。

## データ

状態は真偽値の組み合わせではなく、型で持つ。言語に依存する値（本文）は状態に入れず、描画時に `Question` と表示言語から解決する。

```dart
/// 出題する問題と、その回の選択肢の並び（選択肢IDの順）。
class PracticeItem { Question question; List<String> choiceOrder; }

/// 解答。正誤は選んだ選択肢のIDで決める（表示位置は使わない）。
class Answer {
  PracticeItem item; String selectedChoiceId;
  bool get isCorrect => item.question.answerIds.contains(selectedChoiceId);
}

sealed class PracticeState {}
final class Asking extends PracticeState {     // 出題中。現在の問題 = items[done.length]
  List<PracticeItem> items; List<Answer> done; // done.length < items.length
}
final class Explaining extends PracticeState { // 解説中。解答済みの現在の問題を見ている
  List<PracticeItem> items; List<Answer> done; Answer current;
}
final class Finished extends PracticeState {   // 結果
  List<Answer> answers;                        // 全問分
  int get correctCount; int get percent;       // 四捨五入
}
```

```mermaid
stateDiagram-v2
  [*] --> Asking: 開始（問題0問なら画面側で「準備中」）
  Asking --> Explaining: select(選択肢ID)
  Explaining --> Asking: next（残りの問題あり）
  Explaining --> Finished: next（最後の問題）
  Finished --> [*]
```

- 遷移は `Asking.select(id)` と `Explaining.next()`。状態に無い操作（解説中の `select`、結果での `next`）はメソッドが無いので呼べない。Notifier は現在の状態が合わないイベントを無視する（連打で2回進まない）。
- 開始 `startPractice(questions, sectionId, seed, limit)` は純関数。`single` の問題だけを、節IDで絞り、`Random(seed)` でシャッフルして先頭 `limit` 問を取り、各問の選択肢もシャッフルする。問題が0問なら `null`。
- 正誤は選択肢IDで判定する。シャッフルは `choiceOrder` にだけ現れ、判定に使わない。

## クラス・Provider の構成

| ファイル | 中身 |
|---|---|
| `lib/practice/practice_session.dart` | `PracticeItem`、`Answer`、`PracticeState`（`Asking`、`Explaining`、`Finished`）、`startPractice`、`practiceQuestionLimit` |
| `lib/providers/content_provider.dart` | `examContentProvider`（`ExamContent` を読む。`currentExamProvider` はここから試験だけを取り出す） |
| `lib/providers/practice_provider.dart` | `practiceSeedProvider`（種を作る `Random`。テストで種つきの `Random` に差し替える）、`practiceProvider`（`AsyncNotifierProvider.autoDispose.family`、引数は `PracticeRequest`（`sectionId` と `seed` のレコード）。値が `null` なら問題0問） |
| `lib/screens/practice_screen.dart` | `PracticeScreen`（読み込み、準備中、状態ごとの切り替え） |
| `lib/widgets/practice/` | `practice_top_bar.dart`（上部バー）、`language_switch.dart`、`question_view.dart`（問題文と選択肢）、`choice_row.dart`（選択肢の行、記号、✓×）、`explanation_view.dart`、`result_view.dart`、`review_row.dart`（見直しの1問） |
| `lib/home/home_model.dart` | `SectionEntry` に節IDを足す |
| `lib/widgets/home/section_node.dart`、`continue_card.dart` | タップで `PracticeScreen` を開く |
| `lib/theme/app_colors.dart` | 不正解の赤、淡色の緑と赤、選択肢の枠の灰色 |

`practiceProvider` は `PracticeScreen` を閉じると破棄する。種は画面を開くときに決めるので、再描画や言語切り替えで問題が変わらない。

## エラー時の動き

読み込み中は中央にインジケーター、失敗時はメッセージと再試行ボタン（ホームと同じ）。問題が0問の節は「この節の問題は準備中です」を出し、閉じるだけ置く。

## テスト観点

- `practice_session_test.dart`: 最大10問、10問未満は全問、0問は `null`、他の節と複数選択問題を除く、同じ種なら同じ順、異なる種で順が変わる、各問の選択肢は元の集合の並べ替え、正誤判定、遷移（出題 → 解説 → 次 → 結果）、正答率の丸め。
- `practice_provider_test.dart`: 状態に合わない操作の無視（連打で2回進まない）、問題0問の節は `null`、`currentExamProvider` は `examContentProvider` の試験。
- 複数の種（例: 0〜49）でシャッフルしても、正解の選択肢を選ぶと正解、他を選ぶと不正解になる。
- ウィジェットテスト: 出題から結果までの一連の流れ（全問正解、一部不正解）、解説の色と文言、見直しの開閉、「もう一度」、ロック中の節はタップしても開かない、問題0問の節。
- 問題画面で日英を切り替えても、解答済みの選択、選択肢の順、進み具合が保たれる（解説画面でも）。
- タップ領域が44×44以上（閉じる、選択肢、次へ、言語切り替え、見直しの行、結果のボタン）。
- 日英で幅390、文字を大きくしても（1.3倍、2倍）`RenderFlex` のはみ出しが出ない。実データの5問を1つの節に付け替えて、出題から見直しを全部開くまで通す。
- 読み込みに失敗したら再試行できる。
- ゴールデン（日英、幅390の演習・解説（不正解）・結果（見直しを1つ開く））。実データの5問を最初の節に付け替えて撮り、`test/practice/goldens/` に置く。ホームと同じく `golden` タグを付け、既定では実行しない。
