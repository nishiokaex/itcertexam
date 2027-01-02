import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itcertexam/app.dart';
import 'package:itcertexam/progress/day.dart';
import 'package:itcertexam/progress/exam_progress.dart';
import 'package:itcertexam/screens/exam_select_screen.dart';
import 'package:itcertexam/settings/app_settings.dart';
import 'package:itcertexam/settings/settings_codec.dart';
import 'package:itcertexam/widgets/home/exam_switcher.dart';
import 'package:itcertexam/widgets/home/home_header.dart';
import 'package:itcertexam/widgets/option_row.dart';

import '../home/fixtures.dart' show fixedNow, seededStreak;
import '../preferences.dart';
import '../profile/fixtures.dart' show closeApp, openTab;
import '../progress/fixtures.dart' show encoded;
import 'fixtures.dart';

final _today = Day.fromDateTime(fixedNow);

/// 試験Aの1章の先頭の節が習熟度1、ブックマーク1問。ストリーク3、試験日は18日後。
void _seed({String? selected = examA}) => useInMemoryPreferences(
  saved: {
    examA: encoded(
      ExamProgress(
        sections: {'c0-s0': SectionRecord(mastery: 1, reviewFrom: _today)},
        bookmarkedQuestionIds: const {'c0-s0#1'},
      ),
    ),
  },
  settings: SettingsCodec.encode(
    AppSettings(
      examDates: const {examA: Day(2026, 12, 26)},
      selectedExamId: selected,
    ),
  ),
  streak: seededStreak(_today),
);

/// 保存先には触らずに起動する。続けて呼ぶと再起動になる。
Future<void> _launch(
  WidgetTester tester, {
  ExamBundle? bundle,
  String lang = 'ja',
  double textScale = 1,
  Size size = const Size(390, 1200),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.localesTestValue = [Locale(lang)];
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester.pumpWidget(
    ProviderScope(
      overrides: examOverrides(bundle ?? ExamBundle()),
      retry: (_, _) => null,
      child: const App(),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _inHeader(String text) =>
    find.descendant(of: find.byType(HomeHeader), matching: find.text(text));

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _openSelect(WidgetTester tester, String current) async {
  await _tap(tester, _inHeader(current));
  expect(find.byType(ExamSelectScreen), findsOneWidget);
}

bool _selected(WidgetTester tester, String label) => tester
    .widgetList<OptionRow>(find.byType(OptionRow))
    .singleWhere((row) => row.label == label)
    .selected;

void main() {
  group('ホームからの切り替え', () {
    testWidgets('選ぶとホームに戻り、ホーム、復習、プロフィールが変わる', (tester) async {
      _seed();
      await _launch(tester);
      expect(find.text('1. A章0'), findsOneWidget);
      expect(_inHeader('試験まで18日'), findsOneWidget);
      expect(_inHeader('3'), findsOneWidget);

      await _openSelect(tester, titleA);
      expect(find.text('学習する試験'), findsOneWidget);
      expect(find.text('AAA-01'), findsOneWidget);
      expect(find.text('BBB-02'), findsOneWidget);
      expect(_selected(tester, titleA), isTrue);
      expect(_selected(tester, titleB), isFalse);

      await _tap(tester, find.text(titleB));
      expect(find.byType(ExamSelectScreen), findsNothing);
      expect(_inHeader(titleB), findsOneWidget);
      expect(find.text('1. B章0'), findsOneWidget);
      expect(find.text('1. A章0'), findsNothing);
      expect(find.text('未開始'), findsNWidgets(2));
      expect(_inHeader('試験まで18日'), findsNothing);
      expect(_inHeader('3'), findsOneWidget, reason: 'ストリークは全試験で1つ');

      await openTab(tester, '復習');
      expect(find.text('ブックマーク（0）'), findsOneWidget);
      await openTab(tester, 'プロフィール');
      expect(find.text('未設定'), findsOneWidget);
      expect(find.text('1. B章0'), findsOneWidget);

      // 戻すと、試験Aの学習データがそのまま出る。
      await openTab(tester, 'ホーム');
      await _openSelect(tester, titleB);
      await _tap(tester, find.text(titleA));
      expect(find.text('17%'), findsOneWidget);
      await openTab(tester, '復習');
      expect(find.text('ブックマーク（1）'), findsOneWidget);
    });

    testWidgets('再起動しても、選んだ試験が開く', (tester) async {
      _seed();
      await _launch(tester);
      await _openSelect(tester, titleA);
      await _tap(tester, find.text(titleB));
      await closeApp(tester);
      await _launch(tester);
      expect(_inHeader(titleB), findsOneWidget);
    });

    testWidgets('学習中の試験を選ぶか、戻るボタンなら、何も変わらない', (tester) async {
      _seed();
      await _launch(tester);
      await _openSelect(tester, titleA);
      await _tap(tester, find.text(titleA).last);
      expect(find.byType(ExamSelectScreen), findsNothing);
      expect(_inHeader(titleA), findsOneWidget);

      await _openSelect(tester, titleA);
      await _tap(tester, find.byTooltip('戻る'));
      expect(find.byType(ExamSelectScreen), findsNothing);
      expect(_inHeader(titleA), findsOneWidget);
      expect(find.text('1. A章0'), findsOneWidget);
    });

    testWidgets('続けて2回タップしても、ホームまで閉じない', (tester) async {
      _seed();
      await _launch(tester);
      await _openSelect(tester, titleA);
      await tester.tap(find.text(titleB));
      await tester.tap(find.text('AAA-01'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(_inHeader(titleB), findsOneWidget);
    });

    testWidgets('章の開閉は、別の試験に引き継がない', (tester) async {
      _seed();
      await _launch(tester);
      await _tap(tester, find.text('2. A章1'));
      expect(find.text('A節1-0'), findsOneWidget);

      await _openSelect(tester, titleA);
      await _tap(tester, find.text(titleB));
      expect(find.text('B節0-0'), findsOneWidget);
      expect(find.text('B節1-0'), findsNothing);
    });

    testWidgets('試験が1つなら、切り替えのUIも初回の画面も出ない', (tester) async {
      useInMemoryPreferences();
      await _launch(tester, bundle: ExamBundle(examIds: [examA]));
      expect(find.text('1. A章0'), findsOneWidget);
      expect(find.text(titleA), findsNothing);
      expect(find.byType(ExamSelectScreen), findsNothing);
    });

    testWidgets('一覧を読めなければ切り替えのUIを出さず、学習は続けられる', (tester) async {
      _seed();
      await _launch(
        tester,
        bundle: ExamBundle()..failing.add('$examB/exam.json'),
      );
      expect(find.text('1. A章0'), findsOneWidget);
      expect(find.text(titleA), findsNothing);
    });

    testWidgets('選んだ試験を読めなくても、再試行か別の試験への切り替えで戻れる', (tester) async {
      for (final recover in [
        (ExamBundle bundle) async {
          bundle.failing.clear();
          await _tap(tester, find.text('再試行'));
          expect(_inHeader(titleB), findsOneWidget);
        },
        (ExamBundle bundle) async {
          await _tap(tester, find.byType(ExamSwitcher));
          await _tap(tester, find.text(titleA));
          expect(_inHeader(titleA), findsOneWidget);
        },
      ]) {
        _seed(selected: examB);
        final bundle = ExamBundle()..failing.add('$examB/questions.json');
        await _launch(tester, bundle: bundle);
        expect(find.text('1. B章0'), findsNothing);
        expect(find.text(titleB), findsOneWidget);
        await recover(bundle);
        await closeApp(tester);
      }
    });

    testWidgets('学習履歴の削除は、学習中の試験の名前を出す', (tester) async {
      _seed(selected: examB);
      await _launch(tester);
      await openTab(tester, 'プロフィール');
      await _tap(tester, find.text('学習履歴の削除'));
      expect(find.textContaining('「$titleB」'), findsOneWidget);
      await _tap(tester, find.text('削除する'));
      await openTab(tester, 'ホーム');
      expect(_inHeader('3'), findsOneWidget);
      await _openSelect(tester, titleB);
      await _tap(tester, find.text(titleA));
      expect(find.text('17%'), findsOneWidget, reason: '試験Aの記録は残る');
    });
  });

  group('初回の起動', () {
    testWidgets('試験選択画面が出て、選ぶとその試験のホームが開き、次からは出ない', (tester) async {
      useInMemoryPreferences();
      await _launch(tester);
      expect(find.byType(ExamSelectScreen), findsOneWidget);
      expect(find.byTooltip('戻る'), findsNothing);
      expect(
        find.byIcon(const IconData(0xe156, fontFamily: 'MaterialIcons')),
        findsNothing,
      );
      expect(_selected(tester, titleA), isFalse);
      expect(find.text('ホーム'), findsNothing);

      await _tap(tester, find.text(titleB));
      expect(find.byType(ExamSelectScreen), findsNothing);
      expect(_inHeader(titleB), findsOneWidget);
      expect(find.text('1. B章0'), findsOneWidget);

      await closeApp(tester);
      await _launch(tester);
      expect(_inHeader(titleB), findsOneWidget);
    });

    testWidgets('先頭の試験を選んでも、次からは出ない', (tester) async {
      useInMemoryPreferences();
      await _launch(tester);
      await _tap(tester, find.text(titleA));
      expect(_inHeader(titleA), findsOneWidget);
      await closeApp(tester);
      await _launch(tester);
      expect(find.byType(ExamSelectScreen), findsNothing);
    });

    testWidgets('選ばずに閉じると、次の起動でも出る', (tester) async {
      useInMemoryPreferences();
      await _launch(tester);
      await closeApp(tester);
      await _launch(tester);
      expect(find.byType(ExamSelectScreen), findsOneWidget);
    });

    testWidgets('学習データがあって未選択なら、出さずに先頭の試験で始まる', (tester) async {
      _seed(selected: null);
      await _launch(tester);
      expect(find.byType(ExamSelectScreen), findsNothing);
      expect(_inHeader(titleA), findsOneWidget);
      expect(find.text('17%'), findsOneWidget);
    });

    testWidgets('使っている途中で学習履歴を削除しても、その場では出さない', (tester) async {
      _seed(selected: null);
      await _launch(tester);
      await openTab(tester, 'プロフィール');
      await _tap(tester, find.text('学習履歴の削除'));
      await _tap(tester, find.text('削除する'));
      expect(find.byType(ExamSelectScreen), findsNothing);
    });

    testWidgets('一覧を読めなければ、再試行できる', (tester) async {
      useInMemoryPreferences();
      final bundle = ExamBundle()..failing.add('$examB/exam.json');
      await _launch(tester, bundle: bundle);
      expect(find.text('読み込めませんでした'), findsOneWidget);
      bundle.failing.clear();
      await _tap(tester, find.text('再試行'));
      expect(find.text(titleB), findsOneWidget);
    });
  });

  group('アクセシビリティ', () {
    testWidgets('読み上げとタップ領域', (tester) async {
      final semantics = tester.ensureSemantics();
      _seed();
      await _launch(tester);
      expect(
        tester.getSemantics(_inHeader(titleA)),
        isSemantics(
          label: '学習する試験、$titleA',
          isButton: true,
          hasTapAction: true,
        ),
      );
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));

      await _openSelect(tester, titleA);
      for (final (title, code, checked) in [
        (titleA, 'AAA-01', true),
        (titleB, 'BBB-02', false),
      ]) {
        expect(
          tester.getSemantics(find.text(code)),
          isSemantics(
            label: '$title\n$code',
            isButton: true,
            isInMutuallyExclusiveGroup: true,
            hasCheckedState: true,
            isChecked: checked,
            hasTapAction: true,
          ),
        );
      }
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      semantics.dispose();
    });

    for (final lang in ['ja', 'en']) {
      for (final scale in [1.0, 1.5, 2.0]) {
        for (final width in [320.0, 390.0]) {
          testWidgets('はみ出さず省略もしない（$lang、文字$scale倍、幅${width.toInt()}）', (
            tester,
          ) async {
            void expectFits() {
              expect(tester.takeException(), isNull);
              for (final p in tester.renderObjectList<RenderParagraph>(
                find.byType(RichText),
              )) {
                expect(
                  p.didExceedMaxLines,
                  isFalse,
                  reason: p.text.toPlainText(),
                );
              }
            }

            _seed(selected: examB);
            await _launch(
              tester,
              lang: lang,
              textScale: scale,
              size: Size(width, 3000),
            );
            expectFits();
            await _tap(tester, find.byType(ExamSwitcher));
            expect(find.byType(ExamSelectScreen), findsOneWidget);
            expectFits();
          });
        }
      }
    }
  });
}
