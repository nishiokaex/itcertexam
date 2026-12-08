# ホーム画面（章と節の目次）

Issue: #3

## 概要

[ui.md](../ui.md) の3・4章のホーム画面を作る。章と節は #2 の `Exam` から組み立て、章数や節数は画面側で固定しない。

- 対象: ヘッダー、続きから、凡例、章のアコーディオン、節ノード、下部ナビ。
- ストリーク、試験までの日数、各節の習熟度はダミー値。#5（学習データ）で実データに差し替える（#5 でジェムは廃止した。[5-study-history-progress.md](5-study-history-progress.md)）。
- 対象外: 章末テスト、模擬試験、ランキング、学習データの保存、節をタップした先の画面（タップしても何も起きない）。

## 画面・操作

- 基準幅390。縦に「ヘッダー → 続きから → 凡例 → 章の一覧」をスクロールし、下部ナビを固定する。
- 章の行をタップすると開閉する。初期状態は「おすすめの節を含む章」だけ開く。複数の章を同時に開ける。
- 章の行: 左に「2. セキュリティと…」（英語も「2. Security and …」）、右に進捗率、章バッジ（王冠）、開閉の矢印。タイトルは折り返し、省略しない。進捗率が0なら「未開始」。
- 開いた章: 進捗バー、バッジまでの残り節数（バッジ獲得済みなら出さない）、節ノードの2列グリッド。
- 習熟度ドットは、満たした分を緑、残りをグレーにする（青は操作専用）。
- 節ノード: 直径54の円に節番号（「2-1」）。ロックは鍵、習熟度3は王冠。円の下に節名（12、折り返し）。表示は節の状態で決まる（下表）。
- 下部ナビ: ホーム / 復習 / プロフィール。復習は「準備中」、プロフィールは言語切り替えだけを置く仮画面（ui.md 7章。ホームから言語切り替えを移す。#7 で試験日、章バッジ、設定を置く本画面にした。[7-profile-tab.md](7-profile-tab.md)）。

| 状態 | 円 | 付属表示 |
|---|---|---|
| ロック | グレー + 鍵 | なし |
| 学習可能 | 白地に青の枠 + 節番号 | 習熟度の3ドット。復習時期なら右上に黄色の時計 |
| 習熟度3/3 | 王冠 | 復習時期なら右上に黄色の時計 |
| おすすめ | 青の塗りつぶし + 節番号 | 「おすすめ」ラベル |

### 色

| 用途 | 色 |
|---|---|
| 操作（青） | `#2563EB` |
| 完了（緑） | `#16A34A`（章バッジの王冠、進捗バー） |
| 復習（黄） | `#CA8A04`（時計） |
| 炎（仮） | `#EA580C` |

炎は ui.md 9章の未決事項への仮決め。黄は復習用なので使わず、黄と離れた濃いオレンジにした。白地で非テキストの3:1以上。

## データ

状態は真偽値の組み合わせではなく、型で持つ。

```dart
/// 節の見た目を決める状態。ロックと習熟度の矛盾した組み合わせは作れない。
sealed class NodeState {}
final class Locked extends NodeState {}
final class Recommended extends NodeState {}                   // 習熟度0の、おすすめの1節
final class Learnable extends NodeState { int mastery /*0..2*/; bool reviewDue; }
final class Mastered extends NodeState { bool reviewDue; }     // 習熟度3

/// 学習データ側の入力。#5 でここを実データにする。
class SectionProgress { int mastery /*0..3*/; bool reviewDue; }
class ProgressSnapshot {
  Map<String, SectionProgress> sections;   // キーは節ID。無ければ未学習
  int streak; int? daysToExam;   // daysToExam が null なら日数を出さない
  int reviewQuestionCount;                 // 続きから「＋復習N問」
}
```

`buildHomeModel(Exam, ProgressSnapshot, lang) → HomeModel` は純関数で、ui.md 6章の進行ルールを1か所に持つ。

- 節の完了 = 習熟度1以上。節の解放 = 章の最初の節、または章内で前の節が完了。解放済みでも未完了の節が学習可能（習熟度0）。
- おすすめ = 「取り組み中の章」（未完了の節が残る最初の章）の、未完了の最初の節。前の節がすべて完了しているので必ず解放済みで、習熟度は0。全完了なら無し。
- 章の進捗率 = 習熟度の合計 ÷（節数×3）を四捨五入。バッジ = 章の全節が完了。残り節数 = 未完了の節の数。
- 続きから = おすすめの節と `reviewQuestionCount`。おすすめが無ければ非表示。
- `HomeModel` は章（番号、表示名、進捗率、バッジ、残り節数、節の一覧）と節（番号「2-1」、表示名、`NodeState`）を、表示言語で解決済みの文字列で持つ。画面は分岐を持たず、`NodeState` を `switch` で描くだけ。

ダミー値は `dummyProgress(Exam)`（`lib/home/dummy_progress.dart`）が、節の位置から作る（節IDをコードに書かないため）。1章の4節が習熟度3,3,2,1（バッジ獲得）、2章の最初の節が習熟度1で復習時期、他は未学習。`progressSnapshotProvider` は `Exam` を要るので `FutureProvider`。`HomeModel` はヘッダー用に `streak`、`daysToExam` も持つ。炎14、試験まで18日、復習12問。

（#5 で、ダミーは実データに差し替え、`dummy_progress.dart` と `gems` は削除した。）

## クラス・Provider の構成

| ファイル | 中身 |
|---|---|
| `lib/home/node_state.dart` | `NodeState` |
| `lib/home/progress_snapshot.dart` | `SectionProgress`、`ProgressSnapshot` |
| `lib/home/home_model.dart` | `HomeModel`、`ChapterEntry`、`SectionEntry`、`ContinueEntry`、`buildHomeModel` |
| `lib/providers/home_provider.dart` | `currentExamProvider`（`exams.json` の先頭の試験を読む。選択UIは別Issue）、`progressSnapshotProvider`（#5 で実データに差し替えた境界。`lib/providers/progress_provider.dart` へ移した）、`homeModelProvider`（`FutureProvider.family<HomeModel, String>`、引数は言語コード） |
| `lib/theme/app_colors.dart` | 色 |
| `lib/screens/` | `main_shell.dart`（下部ナビ）、`home_screen.dart`、`review_screen.dart`、`profile_screen.dart` |
| `lib/widgets/home/` | `home_header.dart`、`continue_card.dart`、`legend.dart`、`chapter_tile.dart`、`section_node.dart`、`crown_icon.dart`（Material Icons に王冠が無いため描画） |

章の開閉はウィジェットの `State`（画面の一時状態。保存しない）。

## エラー時の動き

読み込み中は中央にインジケーター、失敗時はメッセージと再試行ボタンを出す。

## テスト観点

- `home_model_test.dart`: 解放、おすすめ、進捗率、バッジ、残り節数、続きから、全完了、全未学習、章内のロック、番号の付け方、言語のフォールバック。
- ウィジェットテスト: 初期の開閉状態、タップでの開閉、ノード状態ごとの表示（鍵、王冠、時計、3ドット、おすすめラベル）、凡例、下部ナビ。
- タップ領域が44×44以上（章の行、節ノード、続きから、ナビ）。
- 日英で幅390、文字を大きくしても `RenderFlex` のはみ出しが出ない。
- ゴールデン（日本語・英語、幅390）。macOS のフォントに依存するので `golden` タグを付け、既定では実行しない（`flutter test --tags golden --run-skipped`）。
