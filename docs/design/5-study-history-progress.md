# 学習履歴の保存と進行ルール

Issue: #5

## 概要

節の演習の結果を端末に保存し、習熟度、節の解放、章の進捗率、章バッジ、ストリーク、おすすめ、続きからを実データで動かす。#3 のダミー値（`dummyProgress`）を実データに差し替える。

- 対象: 保存データの形式と読み書き、進行ルール、演習の完了時の記録、ホーム画面の実データ表示、ジェムの廃止。
- 対象外: サーバー同期、課金、模擬試験、分析、復習タブ、試験日の設定（プロフィール。#7）。
- 進行ルールは [ui.md](../ui.md) の6章。オーナーが確定した（2026-12-08）。値は `ProgressRules`（1つのクラス）に集め、変更は1か所で済ませる。

## オーナーの決定（2026-12-08）

- 進行ルールは ui.md 6章の案のとおり確定。
- ジェムは廃止する。獲得も使い道も作らない。ホームのヘッダーはアプリ名と試験までの日数、右にストリーク（炎）だけ。
- マネタイズ方針は無料層がドリル（章・節ごとの演習）、有料層が模擬試験と分析（どちらも未作成）。課金の実装は対象外。保存データは、将来、模擬試験の結果と分析を足せるようにバージョン番号つきで拡張しやすくする（実装はしない）。
- 1回の演習の問題数は #4 の決定（最大10問）に従う。

## 進行ルール（`ProgressRules`）

| 項目 | ルール | 値の置き場所 |
|---|---|---|
| 習熟度 | 演習の正答率が80%以上なら+1。最大3。下がらない | `passPercent = 80`、`maxMastery = 3` |
| 節の完了 | 習熟度1以上 | `completedMastery = 1` |
| 節の解放 | 章内で前の節が完了したら解放。各章の最初の節は常に解放 | `isUnlocked` |
| 章の進捗率 | 習熟度の合計 ÷（節数×`maxMastery`）、四捨五入 | `chapterPercent` |
| 章バッジ | 章の全節が完了 | `hasBadge` |
| 復習時期 | 基準日から1日 / 3日 / 7日後（習熟度1 / 2 / 3）に時計を表示 | `reviewIntervalDays = [1, 3, 7]` |
| おすすめ | 未完了の節が残る最初の章（取り組み中の章）の、未完了の最初の節 | `recommendedChapter` |
| ストリーク | 端末の暦の日付で、1日に1回以上、演習を終えると継続。昨日まで続いていて今日まだなら、数字は残す | `streakAfter`、`activeStreak` |

補足の仮決め（ui.md 6章に書かれていない部分。変える場所を右に書く）:

| 項目 | 決定 | 変える場所 |
|---|---|---|
| 正答率の判定 | 四捨五入した%ではなく、`正解数×100 ≥ 問題数×80` の整数で比べる。4/5と8/10は合格、7/9（77.8%）と3/4は不合格 | `masteryAfter` |
| 1回の演習 | 最後の問題まで解いて結果画面に着いた時点で1回。途中で閉じたら記録しない | `PracticeNotifier.next` |
| 復習の基準日 | 正答率が基準以上の演習を終えた日。習熟度が上がった日か、上限3で合格した日。基準未満の演習は基準日を動かさない（復習時期のまま）。「復習時期の節」の演習での扱いは [4-review-streak-due.md](4-review-streak-due.md) | `recordPractice`、`recordDueReview` |
| 習熟度0の節 | 復習時期を出さない | `isReviewDue` |
| 復習の問題数 | 「続きから」の「＋復習N問」は、間違えたままの問題と、復習時期の節の問題の和集合の件数 | `reviewQuestionCount` |
| 間違えた問題 | 演習で不正解にした問題を覚え、あとで正解したら外す | `ExamProgress.wrongQuestionIds` |

## データ

### 保存形式

`shared_preferences`（`SharedPreferencesAsync`）に、試験ごとに1つのキー `itcertexam.progress.<試験ID>` で、JSON 文字列を保存する。

```json
{
  "version": 1,
  "sections": {
    "iam": { "mastery": 2, "reviewFrom": "2026-12-08" }
  },
  "wrongQuestionIds": ["q0003"],
  "streak": { "count": 3, "lastDay": "2026-12-08" }
}
```

- `sections` のキーは節ID。無ければ未学習。`reviewFrom` は復習の基準日（`yyyy-MM-dd`、端末の暦の日付）。習熟度0なら無し。
- `streak.lastDay` は最後に演習を終えた日。ストリークは、のちに全試験で1つの保存データへ移した（[7-exam-switching.md](7-exam-switching.md)）。
- 日付は時刻を持たない `Day`（年月日）で持ち、日数の差は UTC の暦で数える（夏時間で1日がずれない）。

### 型

```dart
class SectionRecord { int mastery /*0..maxMastery*/; Day? reviewFrom; }
class StreakRecord  { int count; Day? lastDay; }
class ExamProgress  {                 // 1試験の保存データそのもの
  Map<String, SectionRecord> sections; Set<String> wrongQuestionIds; StreakRecord streak;
}
```

`ExamProgress` は不変で、`ProgressRules.recordPractice(progress, sectionId:, answers:, today:)` が新しい `ExamProgress` を返す純関数。画面用の `ProgressSnapshot`（#3）は `ProgressRules.snapshot(progress, exam, questions, today)` が作る。`ProgressSnapshot` から `gems` を消す。

### バージョンと拡張

- `version` は保存形式の版。今は1。読み込みで版が違うか、JSON が壊れているか、値が範囲外なら、保存データなしとして扱い、次の保存で上書きする。アプリを落とさない。
- 版を上げるときは、`ProgressCodec` に古い版から新しい版への変換を足す。版1より前は存在しないので、変換はまだ無い。
- 将来、模擬試験の結果と分析を足すときは、`ExamProgress` に項目を足して版を上げる（例: `mockExams`）。#5 では作らない。
- 試験日は #7（プロフィール）で設定する。学習履歴を削除しても残るよう、このドキュメントではなく、別の設定ドキュメント（`itcertexam.settings`）に持つ（[7-profile-tab.md](7-profile-tab.md)）。#5 では持たず、ホームは日数を出さない（`daysToExam` は null）。

## クラス・Provider の構成

| ファイル | 中身 |
|---|---|
| `lib/progress/day.dart` | `Day`（年月日、`parse`、`toString`、`daysUntil`） |
| `lib/progress/exam_progress.dart` | `SectionRecord`、`StreakRecord`、`ExamProgress` |
| `lib/progress/progress_rules.dart` | `ProgressRules`（上の表の値と判定。画面にも保存にも依存しない） |
| `lib/progress/progress_codec.dart` | `ExamProgress` と JSON の変換、版と検証 |
| `lib/progress/progress_store.dart` | `ProgressStore`（`SharedPreferencesAsync` で試験IDごとに読み書き） |
| `lib/providers/progress_provider.dart` | `sharedPreferencesProvider`、`clockProvider`（`DateTime Function()`、テストで差し替え）、`progressProvider`（`AsyncNotifier<ExamProgress>`、`recordPractice`）、`progressSnapshotProvider`（#3 の境界。実データに差し替え） |
| `lib/providers/practice_provider.dart` | `next()` で `Finished` になったら `recordPractice` を呼ぶ |
| `lib/home/home_model.dart` | 習熟度の値と判定を `ProgressRules` から使う。`HomeModel` から `gems` を消す |
| `lib/home/node_state.dart`、`lib/widgets/home/` | 習熟度の上限、ドット数、ラベルの「/3」は `ProgressRules.maxMastery` から使う。`masteryLevel` の文言は `{level}/{max}` |
| `lib/home/dummy_progress.dart` | 削除 |
| `lib/widgets/home/home_header.dart` | ジェムを消す |
| `lib/theme/app_colors.dart` | `gem` を消す |

`ProgressRules` の判定は、画面や試験データに頼らないよう、節の習熟度の列（`List<int>`）などの値を受ける（`isUnlocked(masteries, index)`、`chapterPercent(masteries)`、`hasBadge(masteries)`、`recommendedChapter(chapters)`）。

`progressProvider` と `progressSnapshotProvider` は、試験IDと問題を `examContentProvider` から読む（`currentExamProvider` は経由しない）。ホームを `currentExamProvider` だけ差し替えて開くテストは、`progressSnapshotProvider` か `examContentProvider` も差し替える。

`ProgressNotifier.recordPractice` は、メモリ上の状態を先に更新し、そのあと保存する。保存に失敗しても画面は止めず、次の記録で保存し直す。

## 画面

ホームのレイアウトは #3 のまま、ジェムだけ消す。ヘッダーは左にアプリ名と試験までの日数（日数が無ければ名前だけ）、右にストリーク（炎）。ストリークは0でも出す。演習から戻ると、`progressSnapshotProvider` が更新されてホームが再描画される。

## 日付をまたぐとき

ストリークと復習時期は今日の日付で決まる。アプリが前面に戻ったとき（`AppLifecycleState.resumed`）に `MainShell` が `progressSnapshotProvider` を作り直し、開いたまま日付をまたいでも今日の値にする。端末の時計が戻っても、ストリークの数と最後の日は変えない。

## エラー時の動き

- 保存データが無い、壊れている、版が違う: 未学習として始める。
- 保存に失敗: 画面は進める。メモリ上の記録は残り、次の保存で書き直す。
- 試験データに無い節IDの記録: 表示では無視する（保存データには残す）。

## テスト観点

- `progress_rules_test.dart`: 正答率79%と80%（問題数100）、4/5・8/10の合格と3/4・7/9の不合格、習熟度の上限3と下がらないこと、完了、節の解放（章の最初は常に解放、前の節が未完了ならロック）、章の進捗率の四捨五入、章バッジ、復習時期（習熟度ごとに1/3/7日後の前日、当日、翌日）、基準未満の演習で基準日が動かないこと、おすすめ（取り組み中の章、全完了で無し）、ストリーク（同じ日は増えない、翌日で+1、2日空くと1、月またぎ・年またぎ・夏時間の日、昨日までなら表示を残す、2日空くと0）、復習の問題数、間違えた問題の追加と除去。
- `progress_codec_test.dart`: 往復で同じ、版違い、壊れた JSON、型違い、範囲外の習熟度、未知の項目、空。
- `progress_store_test.dart`: 保存して、新しい `ProviderContainer`（再起動の模擬）で復元できる。試験IDごとに分かれる。壊れたデータでも読める。
- `progress_provider_test.dart`: 演習を最後まで解くと記録され、再起動後も残る。途中で閉じると記録しない。日付をまたぐとストリークが動く。
- ホームのウィジェットテストとゴールデン: 実データ（保存データから作る）で、ジェムが出ない、ストリークが出る、日英の幅390、タップ領域44以上。
