# プロフィールタブ（試験日と設定）

Issue: #7

## 概要

プロフィールタブに、試験日の設定、獲得した章バッジ、設定（言語、学習履歴の削除）を置く。設定は端末に保存し、再起動後も残す。試験日を設定すると、ホームのヘッダーに「試験まで N日」を出す（#5 までは `daysToExam` が常に null）。

- 対象: プロフィール画面、設定の保存、試験日からホームの日数への反映、言語の保存と起動時の復元、学習履歴の削除、章バッジの表示。
- 対象外: ユーザー登録、課金、ジェム、テーマ（下の決定 2）、復習タブ。

## オーナーの決定（2026-12-08）

1. 画面は上から 試験日 / 章バッジ / 設定（言語、学習履歴の削除）。色と形は [ui.md](../ui.md) 2章とホームに合わせる（白基調のフラット、細い境界線、青だけが操作色、緑は完了、入れ子のカードなし、文字16/14/12、タップ領域44以上、基準幅390）。学習履歴の削除は、確認ダイアログを出してから実行する。キャンセルなら何も消さない。
2. ダークテーマは入れない。プロフィールにテーマの項目を出さず、テーマも保存しない。ui.md の「言語、テーマ、履歴の削除」からテーマを外す。入れるときは別の Issue で、保存データの版を上げる。
3. 試験日は `showDatePicker`（最初に選べる日は今日）で決め、消すこともできる。設定済みで今日が試験日以前ならホームのヘッダーに「試験まで N日」を出し、未設定なら出さない。日数の差は `Day.daysUntil` で数える。
4. 言語（端末設定 / 日本語 / 英語）は保存して、再起動後も復元する。#4 までの `SegmentedButton` と `LocaleNotifier` はこれに置き換える。起動時に別の言語を一瞬出さない。
5. 章バッジは保存した学習データから決める。プロフィールにすべての章を出し、獲得済みは緑、未獲得は灰色で控えめに見せる。
6. ジェム、課金、ログインの入口は出さない。

## 仮決め

オーナーの決定に書かれていない部分。PR の「オーナーに確認したいこと」に載せる。変える場所を右に書く。

| 項目 | 決定 | 変える場所 |
|---|---|---|
| 試験日が今日 | 日数0のとき、ヘッダーは「試験まで0日」ではなく「試験は今日」（英語 Exam today） | `HomeHeader`、`examToday` |
| 試験日を過ぎた | ホームのヘッダーには何も出さない。プロフィールには日付を残し、「試験日を過ぎました」の注記を出す。自動では消さない | `ProgressRules.daysToExam`、`ExamDateSection` |
| 試験日の選べる範囲 | 今日から5年後の年末まで。過ぎた試験日を変更するときは、今日を最初の選択にする | `ExamDateSection` |
| 試験日の持ち方 | 試験IDごと。ホームとプロフィールは、学習中の試験の日付だけを扱う | `AppSettings.examDates` |
| 壊れた設定 | 版違い・JSON 破損・未知の言語・存在しない日付のどれでも、設定全体を既定値（端末の言語、試験日なし）として扱う。言語だけ、日付だけを救わない | `SettingsCodec.decode` |
| 演習画面の日英切り替え | 今までどおりアプリ全体の言語を切り替える。今回から保存もする（言語を `日本語` / `English` に変えるのと同じ） | `LanguageSwitch` |
| 履歴削除の対象 | 学習中の試験の学習データだけ。習熟度、復習時期、間違えた問題をまとめて消す。ストリーク、ほかの試験、設定は消さない（[7-exam-switching.md](7-exam-switching.md) で変更） | `ProgressNotifier.clear` |
| 削除後の通知 | 「学習履歴を削除しました」をスナックバーで出す | `SettingsSection` |
| 削除ボタンの色 | 赤は不正解だけに使うので、削除も青の文字ボタン（確認ダイアログ） | `_DeleteHistoryDialog` |
| 章バッジの見た目 | 円（獲得済み: 淡い緑に緑の王冠とチェック、未獲得: 灰色に灰色の王冠）。操作できる要素ではないのでタップ不可 | `BadgeSection` |
| 言語の選択UI | 3つの行（チェックで現在値を示す）。ドロップダウンやセグメントにしない（タップ領域44以上と文字の拡大に強いため） | `SettingsSection` |

## 画面・操作

```
┌──────────────────────────────┐
│ 試験日                         │
│ 2026年12月26日            変更 │  行全体をタップで日付選択
│ 試験日を消す                   │  設定済みのときだけ
│ (試験日を過ぎました)            │  過ぎたときだけ
├──────────────────────────────┤
│ 章バッジ                       │
│ (王冠) 1. クラウドの概念 ✔獲得済み │
│ (王冠) 2. セキュリティと… 未獲得  │
│ ...                            │
├──────────────────────────────┤
│ 設定                           │
│ 言語                           │
│ 端末設定                    ✔ │
│ 日本語                         │
│ English                        │
├──────────────────────────────┤
│ 学習履歴の削除             🗑 │  → 確認ダイアログ
├──────────────────────────────┤
│   ホーム     復習     プロフィール  │
└──────────────────────────────┘
```

- 画面全体は縦にスクロールする。
- 試験日が未設定なら「未設定」と「設定する」を出す。行をタップすると日付選択が開き、決定すると保存して画面とホームに反映する。やめたら何も変えない。
- 「試験日を消す」で未設定に戻す。
- 言語の行をタップすると、すぐ表示言語が変わり、保存する。「端末設定」は端末の言語に従う。端末の言語が日英以外のときは、Flutter の既定（`supportedLocales` の先頭）で英語になる（#3 からの動き）。
- 「学習履歴の削除」をタップすると確認ダイアログを出す。本文は消えるもの（習熟度、章バッジ、間違えた問題など）と、残るもの（ストリーク、試験日、言語）、元に戻せないことを書く。「削除する」で実行し、「キャンセル」では何も消さない。
- 章バッジは、獲得（その章の全節が完了）で決まる。ホームの章の行の王冠と同じ判定（`ProgressRules.hasBadge`）で、習熟度が下がらないので一度獲得したら消えない（履歴を削除した場合を除く）。
- 読み上げ: 章バッジの行は「章名 獲得済み」のように1つにまとめる。言語の行は排他選択として読む。

ホームのヘッダー（#3 のレイアウトのまま）:

| 状態 | 表示（日本語 / 英語） |
|---|---|
| 試験日が未設定 | 日数の行を出さない |
| 試験日が明日以降 | 試験まで N日 / N days to exam（1日は 1 day to exam） |
| 試験日が今日 | 試験は今日 / Exam today |
| 試験日を過ぎた | 日数の行を出さない |

## データ

### 保存形式

学習データ（`itcertexam.progress.<試験ID>`、#5）とは別のドキュメントに、アプリ全体の設定として保存する。`shared_preferences`（`SharedPreferencesAsync`）のキーは `itcertexam.settings`。

```json
{
  "version": 1,
  "language": "system",
  "examDates": { "aws-clf-c02": "2026-12-26" }
}
```

- `language` は `system` / `ja` / `en`。
- `examDates` のキーは試験ID、値は端末の暦の日付（`yyyy-MM-dd`）。無ければ未設定。
- 学習データと別にするので、学習履歴を削除しても設定は残る。#5 は試験日を「同じドキュメントに足せる」としていたが、この理由で別にする（[5-study-history-progress.md](5-study-history-progress.md) も直した）。
- テーマは保存しない（決定 2）。
- `version` は保存形式の版で、今は1。読み込みで版が違うか、JSON が壊れているか、値が範囲外なら、既定値として扱い、次の保存で上書きする。アプリを落とさない。版を上げるときは `SettingsCodec` に古い版からの変換を足す。

### 型

```dart
enum AppLanguage { system, ja, en }          // locale: system は null
class AppSettings {                          // 不変。更新は新しい値を返す
  AppLanguage language; Map<String, Day> examDates;
  withLanguage(...); withExamDate(examId, Day?);
}
```

試験日までの日数は `ProgressRules.daysToExam(Day? examDate, Day today)`（純関数）。試験日が無い、または過ぎていれば null、今日なら0。`ProgressRules.snapshot` に `examDate` を足し、`ProgressSnapshot.daysToExam` に入れる（0は「今日」）。

## クラス・Provider の構成

| ファイル | 中身 |
|---|---|
| `lib/settings/app_settings.dart` | `AppSettings`、`AppLanguage`（純粋） |
| `lib/settings/settings_codec.dart` | `SettingsCodec`（JSON の変換、版と検証。`ProgressCodec` と同じく投げない） |
| `lib/settings/settings_store.dart` | `SettingsStore`（`SharedPreferencesAsync` で読み書き） |
| `lib/providers/settings_provider.dart` | `settingsProvider`（`AsyncNotifier<AppSettings>`、`setLanguage`、`setExamDate`）、`examDateProvider`（学習中の試験の試験日） |
| `lib/providers/locale_provider.dart` | `localeProvider`（設定から導く `Provider<Locale?>`。`LocaleNotifier` は削除） |
| `lib/providers/progress_provider.dart` | `progressSnapshotProvider` が `examDateProvider` を読む。`ProgressNotifier.clear()` を追加 |
| `lib/progress/progress_store.dart` | `remove(examId)` を追加 |
| `lib/progress/progress_rules.dart` | `daysToExam`、`snapshot` の `examDate` |
| `lib/progress/day.dart` | `toDateTime()` を追加（表示と日付選択用） |
| `lib/app.dart` | 設定を読み終えるまで何も描かない（白一色）。読み終えたら `localeProvider` の言語で `MaterialApp` を出す |
| `lib/screens/profile_screen.dart` | 3つのセクションを縦に並べる |
| `lib/widgets/profile/` | `ExamDateSection`、`BadgeSection`、`SettingsSection`、`SectionHeading` |
| `lib/widgets/home/home_header.dart` | 日数0なら「試験は今日」 |
| `lib/widgets/practice/language_switch.dart` | `settingsProvider` の `setLanguage` を呼ぶ（保存される） |

`SettingsNotifier` は `ProgressNotifier` と同じく、メモリ上の状態を先に更新し、そのあと保存する。保存に失敗しても画面は止めず、次の保存で書き直す。`ProgressNotifier.clear()` も、メモリ上を `ExamProgress.empty` にしてから保存を削除し、削除に失敗しても画面は初期状態にする。

章バッジは `homeModelProvider`（`ChapterEntry.hasBadge`）から読む。獲得の判定を別に持たない。「日数を過ぎたか」の判定も、ホームと同じ `progressSnapshotProvider`（日数が null で、試験日がある）から読み、二重に持たない。

起動時は `settingsProvider` を待ってから `MaterialApp` を作る。読み込みは端末内の1キーなので短い。待つ間は白一色を出し、端末の言語から保存した言語への一瞬の切り替わりを見せない。

## エラー時の動き

- 設定が無い、壊れている、版が違う: 既定値で始める（端末の言語、試験日なし）。
- 設定の保存に失敗: 画面は進める。メモリ上の設定は残り、次の保存で書き直す。
- 学習履歴の保存の削除に失敗: 画面は初期状態に戻る。ただし再起動すると前の履歴が残っている可能性がある。次に演習を記録すると、その時点のメモリ上の状態で上書きされる。
- 試験データの読み込みに失敗: 試験日の行は操作できず、章バッジは「読み込めませんでした」を出す。言語の選択は使える。
- 試験日が日付選択の範囲外（古い、または遠すぎる）: 範囲内に丸めて選択を開く。保存値は選び直すまで変えない。

## 日付をまたぐとき

「試験日を過ぎたか」と日数は今日の日付で決まる。#5 のとおり、アプリが前面に戻ったとき（`AppLifecycleState.resumed`）に `progressSnapshotProvider` を作り直すので、開いたまま日付をまたいでもホームとプロフィールが今日の値になる。

## テスト観点

- `settings_codec_test.dart`: 往復、3つの言語、保存形式、無い・壊れた JSON・型違い・欠けた項目、版違い、未知の言語、存在しない日付、未知の項目。
- `settings_provider_test.dart`: 言語と試験日が再起動後に残る（新しい `ProviderContainer`）、試験IDごとに分かれる、言語を変えても試験日が残る、保存キー、壊れたデータからの復旧、保存の失敗。
- `progress_rules_test.dart`: 試験までの日数（今日=0、明日=1、過ぎた、未設定、月またぎ・年またぎ・うるう日・夏時間）、`snapshot` への反映。
- `progress_store_test.dart`、`progress_provider_test.dart`: 削除で未学習に戻り再起動後も戻らない、試験日と言語は残る、ほかの試験は残る、削除の失敗。
- `profile_screen_test.dart`（ウィジェット）: 日付選択で保存してホームに「試験まで18日」、今日より前は選べない、やめると変わらない、変更、消す、今日・明日・過ぎた日、日付をまたぐ、英語の文言。言語の選択と反映、再起動後の復元、起動時に別の言語を出さない、壊れた設定。履歴削除はキャンセルで残る、削除で初期状態に戻り試験日と言語は残る。章バッジの獲得済みと未獲得。テーマ・ジェム・課金・ログインの入口が無い。タップ領域44以上、幅390のはみ出し。
- `home_screen_test.dart`: 日数0と1の表示。
- ゴールデン（`test/profile/goldens/`、幅390、日英）: プロフィール（試験日あり・なし）、削除の確認ダイアログ、試験日ありのホーム。
