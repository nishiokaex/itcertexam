# 学習する試験の切り替え

Issue: #7

## 概要

複数の試験を収録したとき、学習する試験を、初回の起動時とホームから選べるようにする。学習データは試験ごとに分け、ストリークだけをアプリ全体で1つにする。

- 対象: 試験の選択と保存、試験選択画面（初回の起動時とホームから）、ストリークの移動と引き継ぎ、学習履歴の削除の範囲。
- 対象外: SAA-C03 のデータの追加（#8）、試験をまたいだ復習や集計。

この Issue を終えても、収録する試験は1つなので、見た目は削除の文言のほかは変わらない。切り替えはテスト用の2つの試験で確かめる。

前提: [4-review-streak-due.md](4-review-streak-due.md)（復習の演習もストリークに数える）。

## 決定

| 項目 | 決定 | 理由 |
|---|---|---|
| 選んだ試験の保存先 | 設定（`itcertexam.settings`）の `selectedExamId` | 言語や試験日と同じく、学習履歴を削除しても残す |
| 初回の起動 | 試験が2つ以上、未選択、学習データ無しのときだけ、試験選択画面を出す（オーナー決定） | 目当ての試験から始められる。すでに使っている人には出さない |
| 未選択で学習データがある | 先頭の試験を使う | これまで学習していた試験のまま続けられる |
| 選んだ試験が一覧に無い | 先頭の試験を使う。保存値は書き換えない | 一覧に戻れば、選び直さずに済む |
| ストリークの保存先 | 独立したキー `itcertexam.streak` | 試験にも設定にも属さない。演習のたびに変わるので、設定と一緒に書き直さない |
| ストリークの引き継ぎ | 最初の読み込みで、試験ごとの学習データから移す | 下の「ストリークの引き継ぎ」 |
| 学習データの Provider | 試験IDを引数に持つ family にする | 読み書きする試験がIDで決まるので、保存の途中で切り替えても別の試験に書き込まない |
| 学習履歴の削除 | 学習中の試験だけ。ストリークは残す | 他の試験の演習で続けたストリークまで消さない |
| 選択のUI | 専用の試験選択画面（オーナー決定） | 試験が増えても並べられ、長い試験名も折り返せる |

## 画面・操作

### ホームのヘッダー

試験が2つ以上のとき、アプリ名の下に学習中の試験名を出す。

```
┌──────────────────────────────┐
│ itcertexam               🔥14 │
│ AWS認定クラウドプラクティショナー ▾ │  ← タップで試験選択画面
│ 試験まで 18日                  │
├──────────────────────────────┤
```

- 文字は14、色は青（操作色）。右に下向きの矢印。タップ領域は高さ44以上。
- 長い名前は折り返す。省略しない。
- 試験が1つのとき、一覧を読み終えていないとき、一覧を読めなかったときは出さない。レイアウトは今のまま。
- 読み上げ: 「学習する試験、（試験名）」のボタンとして読む。

### 試験選択画面

ホームの試験名をタップすると、全画面で開く。下部ナビは出さない。

```
┌──────────────────────────────┐
│ ←  学習する試験                 │
├──────────────────────────────┤
│ AWS認定クラウドプラクティショナー ✔ │
│ CLF-C02                       │
├──────────────────────────────┤
│ （次の試験名）                  │
│ （試験コード）                  │
├──────────────────────────────┤
│                              │
└──────────────────────────────┘
```

- 並びは `exams.json` の順。1行に試験名（16）と試験コード（12）、学習中の試験に青のチェック。行は高さ56以上で、細い線で区切る。長い名前は折り返す。
- 行をタップすると、切り替えてホームに戻る。学習中の試験をタップしたときは、そのまま戻る。
- 左上の戻るボタンと端末の戻る操作では、何も変えずに戻る。
- 画面全体を縦にスクロールする。
- 見た目と読み上げ（排他選択）は、プロフィールの言語の行とそろえる。行の部品を共通にする。

### 初回の起動

次の全部を満たすとき、ホームの代わりに試験選択画面を出す。

- 一度も試験を選んでいない（`selectedExamId` が無い）
- どの試験の学習データ（`itcertexam.progress.` で始まるキー）も無い
- 試験が2つ以上ある

ホームから開いたときとの違い:

- 戻るボタンとチェックを出さない。
- 試験をタップすると、保存してホームを開く。
- 選ばずにアプリを閉じたら、次の起動でもう一度出す。

判定は起動時だけにする。使っている途中で学習履歴を削除しても、その場では出さない（一度も試験を選んでいなければ、次の起動で出る）。

判定が終わるまでは、設定の読み込み中と同じ白一色を出す。条件は上の順に調べ、満たさない時点で打ち切るので、すでに使っている人は試験の一覧の読み込みを待たない。

### 切り替えたあと

- ホーム、復習、プロフィールが、選んだ試験の内容になる。読み込みの間、ホームは今と同じ読み込み中の表示。
- 章の開閉とスクロール位置は引き継がず、その試験の初期状態で開く。
- 試験日と「試験まで N日」は、その試験のもの。ストリークの数は変わらない。
- 演習中は切り替えの入口が無い（演習は全画面で開く）。

### 学習履歴の削除

行の説明とダイアログの本文を変える。対象が分かるように、本文に学習中の試験名を入れる（試験が1つのときも同じ文言）。

| 文言 | 日本語 | 英語 |
|---|---|---|
| `historyDeleteHint` | 学習中の試験の習熟度、バッジなどを消します | Clears mastery, badges and more for the current exam |
| `historyDeleteBody` | 「{exam}」の習熟度、章バッジ、間違えた問題、解答の記録、ブックマークがすべて初期状態に戻ります。ストリークと、試験日・言語の設定は残ります。この操作は元に戻せません。 | Mastery, chapter badges, missed questions, answer history and bookmarks for "{exam}" will all go back to their initial state. Your streak, exam date and language settings stay. This can't be undone. |

試験データを読めていない間は対象が決まらないので、削除の行を押せなくする。

## データ

### 設定（版2）

```json
{
  "version": 2,
  "language": "system",
  "examDates": { "aws-clf-c02": "2027-01-31" },
  "selectedExamId": "aws-clf-c02"
}
```

- `selectedExamId` は、一度も選んでいなければ無し。
- 版1は、`selectedExamId` が無い設定として読む。言語と試験日は残る。

### ストリーク（新しいキー、版1）

キーは `itcertexam.streak`。

```json
{ "version": 1, "count": 3, "lastDay": "2027-01-02" }
```

中身の意味と進め方（`ProgressRules.streakAfter`、`activeStreak`）は変えない。

### 学習データ（版3）

`itcertexam.progress.<試験ID>` から `streak` を外す。版1と版2は、`streak` を無視して読む。ほかの項目は変えない。解答の記録（`itcertexam.history.<試験ID>`）の形式も変えない。

### ストリークの引き継ぎ

1. `itcertexam.streak` があれば、それを使う。引き継ぎはしない。
2. 無ければ、`itcertexam.progress.` で始まる全部のキーから、版1と版2の `streak` を読む。
3. `lastDay` が最も新しいものを採る。同じ日なら `count` の大きいほう。1つも無ければ0。
4. 結果を `itcertexam.streak` に保存する。

試験の一覧（`exams.json`）ではなく保存キーから探すので、試験データの読み込みを待たない。

学習データを版3で保存するか削除すると、元の `streak` は消える。そのため `ProgressNotifier` は、保存と削除の前に必ず `streakProvider` の読み込み（引き継ぎを含む）を待つ。

## クラス・Provider の構成

| ファイル | 変更 |
|---|---|
| `lib/data/content_repository.dart` | `loadExamDefinition(examId)`（`exam.json` だけを読む。IDとフォルダ名の照合もここ）を分け、`loadExam` からも使う。読み込みに失敗したら `AssetBundle` のキャッシュから消す（失敗も残るので、消さないと再試行が効かない） |
| `lib/providers/content_provider.dart` | `selectedExamIdProvider`、`examListProvider`、`needsExamSelectionProvider`、`reloadExams`（再試行）を追加。`examContentProvider` は選択中の試験を読む |
| `lib/settings/app_settings.dart`、`settings_codec.dart` | `selectedExamId`、`withSelectedExam`、版2 |
| `lib/providers/settings_provider.dart` | `selectExam(examId)` |
| `lib/progress/exam_progress.dart`、`progress_codec.dart` | `ExamProgress` から `streak` を外す。版3。旧版の `streak` だけを読む `decodeLegacyStreak` |
| `lib/progress/streak_codec.dart`、`streak_store.dart` | `StreakRecord` の変換、読み書き、引き継ぎ |
| `lib/providers/streak_provider.dart` | `streakProvider`（`AsyncNotifier<StreakRecord>`、`recordToday`） |
| `lib/progress/progress_rules.dart` | `recordPractice`、`recordReview`、`recordDueReview` からストリークの更新を外す。`snapshot` はストリークを引数で受ける |
| `lib/providers/progress_provider.dart`、`history_provider.dart` | 試験IDの family にする |
| `lib/providers/practice_provider.dart` | 演習を始めた試験のIDに記録する。`Finished` で `streakProvider` の `recordToday` も呼ぶ |
| `lib/home/home_model.dart` | `HomeModel` に `examId` を足す。ホームの本体の `key` にして、切り替えで開閉とスクロールを初期化する |
| `lib/widgets/home/exam_switcher.dart` | ヘッダーの試験名。タップで試験選択画面を開く |
| `lib/screens/exam_select_screen.dart` | 試験選択画面。初回の起動用とホームから開く用を引数で分ける |
| `lib/progress/progress_store.dart` | `savedKeys()`（学習データを保存している全試験のキー。引き継ぎと初回の判定で使う） |
| `lib/app.dart` | `needsExamSelectionProvider` が真なら試験選択画面、偽なら `MainShell` を開く |
| `lib/widgets/option_row.dart` | 言語の行（`_LanguageOption`）を、補足の行を持てる共通の部品にする |
| `lib/screens/home_screen.dart`、`lib/widgets/profile/settings_section.dart`、`lib/screens/practice_screen.dart`、`lib/screens/review_screen.dart`、`lib/providers/review_provider.dart`、`lib/widgets/practice/bookmark_button.dart`、`lib/widgets/review/bookmark_list.dart` | 上の変更に合わせる |

### Provider の流れ

```mermaid
flowchart LR
  S[settingsProvider] -->|selectedExamId| I[selectedExamIdProvider]
  L[exams.json] --> I
  I --> C[examContentProvider]
  C -->|試験ID| P["progressProvider(試験ID)"]
  C --> H[ホーム・復習・プロフィール]
  P --> H
  K[streakProvider] --> H
```

- `selectedExamIdProvider`（`FutureProvider<String>`）は、設定の `selectedExamId` だけを `selectAsync` で見る。言語や試験日の変更で、試験データを読み直さない。
- `examListProvider`（`FutureProvider<List<Exam>>`）は、全試験の `exam.json` を `exams.json` の順に読む。問題は読まない。ホームの試験名と試験選択画面だけが使い、失敗しても、選択済みの試験の学習は続けられる。
- `needsExamSelectionProvider`（`FutureProvider<bool>`）は「初回の起動」の判定。`selectedExamId` だけを見て、試験を選ぶと偽になり、ホームに替わる。
- 学習中の試験のIDは、画面側では `examContentProvider` の試験から取る。表示中の内容と書き込み先がずれない。
- `practiceProvider` は、作るときに読んだ試験のIDを覚え、学習データと解答の記録をそのIDに書く。

## エラー時の動き

- 選んだ試験を読めない: ホームに「読み込めませんでした」と「再試行」を出す。一覧を読めていれば試験名も出し、別の試験に戻せるようにする。Web 版は試験データを通信で読むので起こりうる。
- 初回の起動で、判定に使うデータを読めない: 試験選択画面を出さず、ホームを開く。
- 試験選択画面で一覧を読めない: 「読み込めませんでした」と「再試行」を出す。
- 「再試行」は、どの画面でも `reloadExams` で試験の一覧と内容を読み直す。これまでのホームと復習の「再試行」は、失敗した読み込みをやり直していなかった。
- 設定の保存に失敗: 切り替えは進める。再起動すると前の試験に戻る。
- ストリークが壊れている、版が違う: 0として始める。引き継ぎはやり直さない。
- 引き継いだストリークの保存に失敗: メモリ上の値で進め、次の演習で保存する。
- アプリを古い版に戻す: 新しい版の学習データと設定は読めず、初期状態になる。対応しない。

## テスト観点

- `exam_switching/exam_providers_test.dart`（新規、2つの試験を持つテスト用の `AssetBundle`）: 未選択なら先頭、選んだ試験、一覧に無いIDなら先頭で保存値は残る、言語と試験日の変更で読み直さない、再起動後も選んだ試験、失敗した読み込みのやり直し。起動時に試験選択画面を出すかの判定。試験IDごとに分かれる、引き継ぎの前に版3で上書きしない、削除で他の試験とストリークが残る。2つの試験を同じ日に解いても1日と数える、別の試験を翌日に解くと続く、記録の直後に切り替えても元の試験に保存される。
- `settings_codec_test.dart`: 版2の往復、版1から言語と試験日が残る、`selectedExamId` の型違い。
- `streak_store_test.dart`（新規）: 版1と版2からの引き継ぎ、複数の試験では新しい日を採る、同じ日なら多いほう、学習データが無い・壊れている、2回目は引き継がない、壊れたストリーク、保存の失敗。
- `progress_codec_test.dart`: 版3の往復、版1と版2を読んで習熟度、間違えた問題、ブックマークが残る。
- `practice_provider_test.dart`: 4種類の演習でストリークが進む。
- ウィジェット（`exam_switching/exam_switching_test.dart`、2つの試験）: 試験名の表示、試験選択画面で切り替えるとホームに戻り、ホーム・復習・プロフィールが変わる、試験日が試験ごと、ストリークは同じ、章の開閉が初期化される、同じ試験を選ぶ・戻るでは変わらない、選んだ試験の読み込みに失敗しても戻せる。
- ウィジェット（初回の起動）: 2つの試験で学習データが無いと試験選択画面が出る、選ぶとその試験のホームが開く、再起動後は出ない、選ばずに閉じると次も出る、学習データがあると出ず先頭の試験で始まる、一覧に無いIDを保存していても出ない、判定に失敗したらホームが開く。
- ウィジェット（1つの試験）: 切り替えのUIも、初回の試験選択画面も出ない。
- 既存のウィジェットテスト: 試験データを差し替えて起動するので、`needsExamSelectionProvider` も共通の準備で偽に差し替える。
- アクセシビリティ: タップ領域44以上、読み上げ、幅390で文字サイズ2.0倍でもはみ出さない（日英）。
- ゴールデン: 試験が2つのホームと、試験選択画面（初回とホームから、日英）を追加、削除ダイアログとプロフィールを更新。試験が1つのホームは変わらないこと。
