import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itcertexam/screens/practice_screen.dart';
import 'package:itcertexam/screens/review_screen.dart';
import 'package:itcertexam/widgets/home/continue_card.dart';
import 'package:itcertexam/widgets/home/section_node.dart';
import 'package:itcertexam/widgets/review/review_group_row.dart';

import '../profile/fixtures.dart' show closeApp, openTab;
import 'fixtures.dart';

Finder _solveButton(int index) => find.descendant(
  of: find.byType(ReviewGroupRow).at(index),
  matching: find.byType(FilledButton),
);

bool _enabled(WidgetTester tester, int index) =>
    tester.widget<FilledButton>(_solveButton(index)).onPressed != null;

/// 出ている問題から [count] 問を正解して進める。
Future<void> _solveShown(WidgetTester tester, int count) async {
  for (var n = 1; n <= count; n++) {
    await answerShown(tester);
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
  }
}

void main() {
  group('空の状態', () {
    testWidgets('合計0問、2区分は「なし」で押せず、ブックマークは案内文', (tester) async {
      await pumpReview(tester, empty: true);
      expect(find.text('復習する問題 0問'), findsOneWidget);
      expect(find.text('なし'), findsNWidgets(2));
      expect(_enabled(tester, 0), isFalse);
      expect(_enabled(tester, 1), isFalse);
      expect(find.text('ブックマーク（0）'), findsOneWidget);
      expect(find.text('問題画面の旗で、あとで解きたい問題を保存できます'), findsOneWidget);
      expect(find.text('まとめて解く'), findsNothing);
    });

    testWidgets('英語', (tester) async {
      await pumpReview(tester, empty: true, lang: 'en');
      expect(find.text('0 questions to review'), findsOneWidget);
      expect(find.text('None'), findsNWidgets(2));
      expect(find.text('Bookmarks (0)'), findsOneWidget);
      expect(
        find.text('Tap the flag on a question to save it for later'),
        findsOneWidget,
      );
    });
  });

  group('問題がある状態', () {
    testWidgets('区分は重ねて数え、合計は重複なし、ブックマークは問題文と節名', (tester) async {
      await pumpReview(tester);
      expect(find.text('復習する問題 5問'), findsOneWidget);
      expect(find.text('間違えた問題'), findsOneWidget);
      expect(find.text('2問'), findsOneWidget);
      expect(find.text('復習時期の節'), findsOneWidget);
      expect(find.text('4問'), findsOneWidget);
      expect(_enabled(tester, 0), isTrue);
      expect(_enabled(tester, 1), isTrue);
      expect(find.text('ブックマーク（2）'), findsOneWidget);
      expect(find.text('問題1'), findsOneWidget);
      expect(find.text('節0-0'), findsOneWidget);
      expect(find.text('問題6'), findsOneWidget);
      expect(find.text('節0-1'), findsOneWidget);
      expect(find.text('まとめて解く'), findsOneWidget);
    });

    testWidgets('英語では英語の本文と節名を出す', (tester) async {
      await pumpReview(tester, lang: 'en');
      expect(find.text('5 questions to review'), findsOneWidget);
      expect(find.text('Missed questions'), findsOneWidget);
      expect(find.text('Sections due for review'), findsOneWidget);
      expect(find.text('Bookmarks (2)'), findsOneWidget);
      expect(find.text('Question 1'), findsOneWidget);
      expect(find.text('Section 0-0'), findsOneWidget);
      expect(find.text('Practice all'), findsOneWidget);
    });

    testWidgets('ホームの「＋復習N問」とタブの合計が一致する', (tester) async {
      await pumpReview(tester, openReviewTab: false);
      expect(
        find.descendant(
          of: find.byType(ContinueCard),
          matching: find.text('＋復習5問'),
        ),
        findsOneWidget,
      );
      await openTab(tester, '復習');
      expect(find.text('復習する問題 5問'), findsOneWidget);
    });
  });

  group('演習の開始', () {
    testWidgets('「間違えた問題」から始めて結果まで解くと、連続正解が進み、復習へ戻れる', (tester) async {
      await pumpReview(tester);
      await tester.tap(_solveButton(0));
      await tester.pumpAndSettle();
      expect(find.byType(PracticeScreen), findsOneWidget);
      expect(find.text('1 / 2'), findsOneWidget);

      for (var n = 1; n <= 2; n++) {
        await answerShown(tester);
        await tester.tap(find.byType(FilledButton));
        await tester.pumpAndSettle();
      }
      expect(find.text('100%'), findsOneWidget);
      expect(find.text('ホームへ戻る'), findsNothing);

      await tester.tap(find.text('復習へ戻る'));
      await tester.pumpAndSettle();
      expect(find.byType(PracticeScreen), findsNothing);
      // c0-s0#2 は1回正解済みなので外れ、c0-s1#5 は0→1で残る。
      expect(find.text('1問'), findsOneWidget);
      // 復習時期の節の4問と c0-s1#5 で、合計は変わらない。
      expect(find.text('復習する問題 5問'), findsOneWidget);
    });

    testWidgets('「もう一度」は同じ対象で始め直す', (tester) async {
      await pumpReview(tester);
      await tester.tap(find.text('まとめて解く'));
      await tester.pumpAndSettle();
      await _solveShown(tester, 2);
      await tester.tap(find.text('もう一度'));
      await tester.pumpAndSettle();
      expect(find.text('1 / 2'), findsOneWidget);
    });

    testWidgets('「復習時期の節」に合格すると、件数とホームの時計が消える', (tester) async {
      await pumpReview(tester, openReviewTab: false);
      final clock = find.descendant(
        of: find.byType(SectionNode),
        matching: find.byIcon(Icons.schedule),
      );
      expect(clock, findsOneWidget);

      await openTab(tester, '復習');
      await tester.tap(_solveButton(1));
      await tester.pumpAndSettle();
      expect(find.text('1 / 4'), findsOneWidget);
      await _solveShown(tester, 4);
      await tester.tap(find.text('復習へ戻る'));
      await tester.pumpAndSettle();
      expect(find.text('なし'), findsOneWidget);
      expect(_enabled(tester, 1), isFalse);
      // c0-s0#2 は連続2回目の正解で外れ、残りは c0-s1#5 だけ。
      expect(find.text('復習する問題 1問'), findsOneWidget);

      await openTab(tester, 'ホーム');
      expect(clock, findsNothing);
    });

    testWidgets('合格して解く問題が無くなったあとの「もう一度」は、復習する問題が無いと出す', (tester) async {
      await pumpReview(tester);
      await tester.tap(_solveButton(1));
      await tester.pumpAndSettle();
      await _solveShown(tester, 4);
      await tester.tap(find.text('もう一度'));
      await tester.pumpAndSettle();
      expect(find.text('復習する問題はありません'), findsOneWidget);
      expect(find.text('この節の問題は準備中です'), findsNothing);
    });

    testWidgets('ブックマークの行のタップはその1問、「まとめて解く」は全部', (tester) async {
      await pumpReview(tester);
      await tester.tap(find.text('節0-1'));
      await tester.pumpAndSettle();
      expect(find.text('1 / 1'), findsOneWidget);
      expect(find.text('問題6'), findsOneWidget);
      await tester.tap(find.byTooltip('閉じる'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('まとめて解く'));
      await tester.pumpAndSettle();
      expect(find.text('1 / 2'), findsOneWidget);
    });
  });

  group('ブックマークの付け外し', () {
    testWidgets('復習タブの旗で外すと一覧から消え、保存される', (tester) async {
      await pumpReview(tester);
      await tester.tap(find.byTooltip('ブックマークを外す').first);
      await tester.pumpAndSettle();
      expect(find.text('ブックマーク（1）'), findsOneWidget);
      expect(find.byTooltip('ブックマークを外す'), findsOneWidget);

      await closeApp(tester);
      await relaunchReview(tester);
      expect(find.text('ブックマーク（1）'), findsOneWidget);
    });

    testWidgets('問題画面と解説画面の旗で付け外しでき、結果には旗が無い', (tester) async {
      await pumpReview(tester);
      await tester.tap(find.text('まとめて解く'));
      await tester.pumpAndSettle();
      // 2問ともブックマーク済み。問題画面で外す。
      expect(find.byTooltip('ブックマークを外す'), findsOneWidget);
      final size = tester.getSize(find.byTooltip('ブックマークを外す'));
      expect(size.width, greaterThanOrEqualTo(44));
      expect(size.height, greaterThanOrEqualTo(44));
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('ブックマークを外す'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('ブックマークする'), findsOneWidget);
      // 解説画面にも同じ状態の旗があり、押すと付け直せる。
      await answerShown(tester);
      expect(find.byTooltip('ブックマークする'), findsOneWidget);
      await tester.tap(find.byTooltip('ブックマークする'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('ブックマークを外す'), findsOneWidget);
      // 次の問題は別の旗の状態（付いたまま）。解説画面で外す。
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      await answerShown(tester);
      await tester.tap(find.byTooltip('ブックマークを外す'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      expect(find.text('100%'), findsOneWidget);
      expect(find.byTooltip('ブックマークする'), findsNothing);
      expect(find.byTooltip('ブックマークを外す'), findsNothing);

      await tester.tap(find.text('復習へ戻る'));
      await tester.pumpAndSettle();
      expect(find.text('ブックマーク（1）'), findsOneWidget);
    });

    testWidgets('問題画面で付けた旗が復習タブのブックマークに加わる', (tester) async {
      await pumpReview(tester, empty: true);
      // ホームの続きから（最初の節）を解く。
      await openTab(tester, 'ホーム');
      await tester.tap(find.byType(ContinueCard));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('ブックマークする'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('閉じる'));
      await tester.pumpAndSettle();
      await openTab(tester, '復習');
      expect(find.text('ブックマーク（1）'), findsOneWidget);
    });
  });

  group('レイアウト', () {
    for (final lang in ['ja', 'en']) {
      for (final empty in [true, false]) {
        testWidgets('幅390ではみ出さず、タップ領域は44以上（$lang、空=$empty）', (tester) async {
          final semantics = tester.ensureSemantics();
          await pumpReview(tester, lang: lang, empty: empty, textScale: 1.3);
          expect(tester.takeException(), isNull);
          final review = find.byType(ReviewScreen);
          for (final type in [IconButton, TextButton, FilledButton]) {
            for (final element
                in find
                    .descendant(of: review, matching: find.byType(type))
                    .evaluate()) {
              final size = element.size!;
              expect(size.width, greaterThanOrEqualTo(44), reason: '$type');
              expect(size.height, greaterThanOrEqualTo(44), reason: '$type');
            }
          }
          await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
          semantics.dispose();
        });
      }
    }
  });
}
