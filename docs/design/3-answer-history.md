# 解答履歴の保存

Issue: #3

## 概要

演習を最後まで解いたら、問題ごとの解答を端末に保存する。分析と、未出題・苦手な問題を優先する出題のための土台で、この Issue では保存だけをする（見せる画面は作らない）。

- 対象: 保存データの形式と読み書き、4種類の演習の完了時の記録、学習履歴の削除。
- 対象外: 分析の画面、出題の優先順位、途中で閉じた演習の記録、過去の解答の復元、サーバーへの送信。

## 決定

| 項目 | 決定 | 理由 |
|---|---|---|
| 保存する場所 | 学習データ（`ExamProgress`）とは別のキー | 解答のたびに増える。分けておけば、ブックマークの付け外しのたびに全体を書き直さず、片方が壊れてももう片方は残る |
| 記録する時点 | 結果画面に着いた時点で、1回の演習を1件。途中で閉じたら記録しない | 習熟度やストリーク（[5-study-history-progress.md](5-study-history-progress.md)）とそろえる |
| 正誤 | 選んだ選択肢のIDと一緒に保存する | 後から問題の正答を直しても、解いた時点の正誤が残る |
| 節 | 保存しない | 問題IDから分かる |
| 日時 | UTC の日時。暦の日付は、使うときに端末の時間帯で求める | 時間帯の変更で順番が入れ替わらない |
| 上限 | 解答10,000件（`AnswerHistory.maxAnswers`）。超えたら古い演習から、演習ごと消す | 保存のたびに全体を書き直すので、大きさを抑える。126問を約80周できる量 |
| 学習履歴の削除 | 解答の記録も消す。確認ダイアログの文言に含める | 「学習履歴」の一部なので |

## データ

キーは `itcertexam.history.<試験ID>`。`shared_preferences` に JSON 文字列で保存する。

```json
{
  "version": 1,
  "records": [
    {
      "at": "2026-12-08T03:00:00.000Z",
      "kind": "section",
      "answers": [["q0001", "b", true], ["q0002", "a", false]]
    }
  ]
}
```

- `records` は古い順。
- `kind` は演習の種類: `section`（節）、`wrong`（間違えた問題）、`due`（復習時期の節）、`bookmark`（ブックマーク）。
- `answers` は解いた順。1件は `[問題ID, 選んだ選択肢のID, 正解か]`。件数が多いので、項目名を持たない配列にする。
- 試験データから消えた問題のIDも残す。使う側で無視する。
- 学習データ（`itcertexam.progress.<試験ID>`）の形式と版は変えない。

## クラス・Provider の構成

| ファイル | 中身 |
|---|---|
| `lib/progress/answer_history.dart` | `PracticeKind`、`AnswerRecord`、`PracticeRecord`（`PracticeRecord.of` が演習の対象と解答から作る）、`AnswerHistory`（不変。`add` が上限を守った新しい値を返す） |
| `lib/progress/history_codec.dart` | `AnswerHistory` と JSON の変換、版と検証 |
| `lib/progress/history_store.dart` | `HistoryStore`（試験IDごとに読み書き） |
| `lib/providers/history_provider.dart` | `answerHistoryProvider`（`AsyncNotifier<AnswerHistory>`、`add`、`clear`） |
| `lib/providers/practice_provider.dart` | `next()` で `Finished` になったら、進行ルールの記録とあわせて `add` を呼ぶ |
| `lib/providers/progress_provider.dart` | `clear()` で解答の記録も消す |
| `lib/l10n/*.arb` | 削除ダイアログの文言 |

`AnswerHistoryNotifier` の更新は `ProgressNotifier` と同じく、メモリ上の状態を先に更新し、そのあと保存する。

## エラー時の動き

- 保存データが無い、壊れている、版が違う: 記録なしとして始める。投げない。
- 保存に失敗: 画面は進める。メモリ上の記録は残り、次の保存で書き直す。

## テスト観点

- `answer_history_test.dart`: 対象と解答からの変換（4種類）、上限ちょうどと超えたとき、古い演習から演習ごと消えること。
- `history_codec_test.dart`: 往復、UTC での保存、版違い、壊れた JSON、型違い、未知の種類。
- `history_provider_test.dart`: 4種類の演習で記録され、再起動後も残る。途中で閉じると記録しない。試験IDごとに分かれる。学習履歴の削除で消える。保存に失敗しても次の保存で書き直す。壊れたデータでも演習を記録できる。
- 設定画面のテスト: 削除ダイアログの文言に解答の記録が含まれる。
