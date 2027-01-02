import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itcertexam/data/exam_content.dart';
import 'package:itcertexam/providers/content_provider.dart';
import 'package:itcertexam/home/progress_snapshot.dart';
import 'package:itcertexam/progress/day.dart';
import 'package:itcertexam/providers/home_provider.dart';
import 'package:itcertexam/providers/progress_provider.dart';
import 'package:itcertexam/widgets/home/crown_icon.dart';
import 'package:itcertexam/widgets/home/home_header.dart';
import 'package:itcertexam/widgets/home/section_node.dart';
import 'package:material_ui/material_ui.dart';

import '../practice/fixtures.dart';
import 'fixtures.dart';

/// 1章はバッジ獲得、2章（おすすめを含む）は全状態、3章は未開始。
final _exam = examWith([2, 5, 2]);
final _progress = ProgressSnapshot(
  sections: {
    'c0-s0': const SectionProgress(mastery: 3),
    'c0-s1': const SectionProgress(mastery: 3),
    'c1-s0': const SectionProgress(mastery: 3, reviewDue: true),
    'c1-s1': const SectionProgress(mastery: 2, reviewDue: true),
    'c1-s2': const SectionProgress(mastery: 1),
  },
  streak: 14,
  daysToExam: 18,
  reviewQuestionCount: 12,
);

final _fakeData = [
  emptyContent(_exam),
  currentExamProvider.overrideWith((ref) async => _exam),
  progressSnapshotProvider.overrideWith((ref) async => _progress),
];

late final ExamContent _realContent;

Finder node(String title) =>
    find.ancestor(of: find.text(title), matching: find.byType(SectionNode));

Finder inNode(String title, Finder matching) =>
    find.descendant(of: node(title), matching: matching);

/// 読み上げの文言。節ノードはタップ領域なので、中の文言が1つにまとまる。
String spoken(WidgetTester tester, String title) =>
    tester.getSemantics(node(title)).getSemanticsData().label;

Finder tappable(Finder child) =>
    find.ancestor(of: child, matching: find.byType(InkWell)).first;

void main() {
  setUpAll(() async => _realContent = await loadRealContent());

  testWidgets('アプリを開いたまま日付をまたいで戻ると、ストリークが今日の値になる', (tester) async {
    var now = fixedNow;
    await pumpHome(
      tester,
      saved: {
        _realContent.exam.id: seededProgress(
          _realContent.exam,
          const Day(2026, 12, 8),
        ),
      },
      streak: seededStreak(const Day(2026, 12, 8)),
      overrides: [
        examContentProvider.overrideWith((ref) async => _realContent),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    expect(
      find.descendant(of: find.byType(HomeHeader), matching: find.text('3')),
      findsOneWidget,
    );

    now = DateTime(2026, 12, 12, 9);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: find.byType(HomeHeader), matching: find.text('0')),
      findsOneWidget,
    );
  });

  testWidgets('初期はおすすめの節を含む章だけ開き、章の行のタップで開閉する', (tester) async {
    await pumpHome(tester, overrides: _fakeData);
    expect(find.text('節0-0'), findsNothing);
    expect(find.text('節1-0'), findsOneWidget);
    expect(find.text('節2-0'), findsNothing);

    await tester.tap(find.text('3. 章2'));
    await tester.pumpAndSettle();
    expect(find.text('節1-0'), findsOneWidget);
    expect(find.text('節2-0'), findsOneWidget);

    await tester.tap(find.text('2. 章1'));
    await tester.pumpAndSettle();
    expect(find.text('節1-0'), findsNothing);
    expect(find.text('節2-0'), findsOneWidget);
  });

  testWidgets('節ノードは状態ごとに鍵・王冠・時計・3ドット・おすすめを出す', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpHome(tester, overrides: _fakeData);

    expect(inNode('節1-0', find.byType(CrownIcon)), findsOneWidget);
    expect(inNode('節1-0', find.text('2-1')), findsNothing);
    expect(inNode('節1-0', find.byIcon(Icons.schedule)), findsOneWidget);

    expect(inNode('節1-1', find.text('2-2')), findsOneWidget);
    expect(spoken(tester, '節1-1'), contains('習熟度 2/3'));
    expect(inNode('節1-1', find.byIcon(Icons.schedule)), findsOneWidget);

    expect(spoken(tester, '節1-2'), contains('習熟度 1/3'));
    expect(inNode('節1-2', find.byIcon(Icons.schedule)), findsNothing);

    expect(find.text('おすすめ'), findsOneWidget);
    expect(inNode('節1-3', find.text('おすすめ')), findsOneWidget);
    expect(inNode('節1-3', find.text('2-4')), findsOneWidget);

    expect(inNode('節1-4', find.byIcon(Icons.lock)), findsOneWidget);
    expect(inNode('節1-4', find.text('2-5')), findsNothing);

    await tester.tap(find.text('3. 章2'));
    await tester.pumpAndSettle();
    expect(spoken(tester, '節2-0'), contains('習熟度 0/3'));
    expect(inNode('節2-1', find.byIcon(Icons.lock)), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('章の行に進捗率・未開始・バッジ、開いた章にバッジまでの残りを出す', (tester) async {
    await pumpHome(tester, overrides: _fakeData);
    Finder row(String title) =>
        find.ancestor(of: find.text(title), matching: find.byType(Row)).first;

    expect(
      find.descendant(of: row('1. 章0'), matching: find.text('100%')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: row('1. 章0'), matching: find.byType(CrownIcon)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: row('2. 章1'), matching: find.text('40%')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: row('2. 章1'), matching: find.byType(CrownIcon)),
      findsNothing,
    );
    expect(
      find.descendant(of: row('3. 章2'), matching: find.text('未開始')),
      findsOneWidget,
    );
    expect(find.text('バッジまであと2節'), findsOneWidget);
  });

  testWidgets('ヘッダー・続きから・凡例を出す', (tester) async {
    await pumpHome(tester, overrides: _fakeData);
    for (final text in [
      '試験まで18日',
      '14',
      '続きから',
      '2-4 節1-3',
      '＋復習12問',
      '習熟度',
      '復習時期',
      '未解放',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
  });

  testWidgets('ヘッダーにジェムは無く、炎のストリークを出す', (tester) async {
    await pumpHome(tester, overrides: _fakeData);
    expect(find.byIcon(Icons.diamond), findsNothing);
    expect(find.text('420'), findsNothing);
    expect(find.byIcon(Icons.local_fire_department), findsOneWidget);
  });

  testWidgets('ストリークは0でも出し、試験までの日数が無ければ出さない', (tester) async {
    await pumpHome(
      tester,
      overrides: [
        emptyContent(_exam),
        currentExamProvider.overrideWith((ref) async => _exam),
        progressSnapshotProvider.overrideWith((ref) async => progressWith({})),
      ],
    );
    expect(find.byIcon(Icons.local_fire_department), findsOneWidget);
    expect(
      find.descendant(of: find.byType(HomeHeader), matching: find.text('0')),
      findsOneWidget,
    );
    expect(find.text('itcertexam'), findsOneWidget);
    expect(find.textContaining('試験まで'), findsNothing);
  });

  testWidgets('試験日が今日なら「試験は今日」、明日なら「試験まで1日」', (tester) async {
    Future<void> pumpWithDays(int days, {String lang = 'ja'}) async {
      await tester.pumpWidget(const SizedBox.shrink());
      await pumpHome(
        tester,
        lang: lang,
        overrides: [
          emptyContent(_exam),
          currentExamProvider.overrideWith((ref) async => _exam),
          progressSnapshotProvider.overrideWith(
            (ref) async => ProgressSnapshot(
              sections: const {},
              streak: 0,
              daysToExam: days,
              reviewQuestionCount: 0,
            ),
          ),
        ],
      );
    }

    await pumpWithDays(0);
    expect(find.text('試験は今日'), findsOneWidget);
    expect(find.textContaining('試験まで'), findsNothing);
    await pumpWithDays(1);
    expect(find.text('試験まで1日'), findsOneWidget);
    await pumpWithDays(0, lang: 'en');
    expect(find.text('Exam today'), findsOneWidget);
    expect(find.textContaining('days to exam'), findsNothing);
    await pumpWithDays(1, lang: 'en');
    expect(find.text('1 day to exam'), findsOneWidget);
  });

  testWidgets('英語では英語の文言だけを出す', (tester) async {
    await pumpHome(tester, overrides: _fakeData, lang: 'en');
    for (final text in [
      '18 days to exam',
      '2. Chapter title 1',
      '+12 review questions',
      'Recommended',
      '2 sections to badge',
      'Not started',
      'Review due',
      'Home',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
  });

  testWidgets('下部ナビで復習に切り替え、戻っても章の開閉を保つ', (tester) async {
    await pumpHome(tester, overrides: _fakeData);
    await tester.tap(find.text('3. 章2'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('復習'));
    await tester.pumpAndSettle();
    expect(find.text('復習する問題 0問'), findsOneWidget);
    expect(find.text('3. 章2'), findsNothing);

    await tester.tap(find.text('ホーム'));
    await tester.pumpAndSettle();
    expect(find.text('節2-0'), findsOneWidget);
  });

  testWidgets('タップ領域は44×44以上', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpHome(tester, overrides: _fakeData);
    final targets = {
      'chapter row': tappable(find.text('1. 章0')),
      'section node': tappable(find.text('節1-4')),
      'continue card': tappable(find.text('続きから')),
      for (final label in ['ホーム', '復習', 'プロフィール'])
        'nav $label': find.widgetWithText(NavigationDestination, label),
    };
    for (final MapEntry(:key, :value) in targets.entries) {
      final size = tester.getSize(value);
      expect(size.width, greaterThanOrEqualTo(44), reason: key);
      expect(size.height, greaterThanOrEqualTo(44), reason: key);
    }
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    semantics.dispose();
  });

  testWidgets('読み込みに失敗したら再試行できる', (tester) async {
    var calls = 0;
    await pumpHome(
      tester,
      overrides: [
        examContentProvider.overrideWith((ref) async {
          if (calls++ == 0) throw Exception('load failed');
          return ExamContent(exam: _exam, questions: const []);
        }),
        progressSnapshotProvider.overrideWith((ref) async => _progress),
      ],
    );
    expect(find.text('読み込めませんでした'), findsOneWidget);

    await tester.tap(find.text('再試行'));
    await tester.pumpAndSettle();
    expect(find.text('1. 章0'), findsOneWidget);
  });

  for (final lang in ['ja', 'en']) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('実データの全章を開いても幅390ではみ出さず省略もしない'
          '（$lang、文字$scale倍）', (tester) async {
        await pumpHome(
          tester,
          lang: lang,
          textScale: scale,
          height: 4000,
          overrides: [
            examContentProvider.overrideWith((ref) async => _realContent),
          ],
        );
        for (final arrow
            in tester
                .widgetList<Icon>(find.byIcon(Icons.keyboard_arrow_right))
                .toList()) {
          await tester.tap(find.byWidget(arrow));
          await tester.pumpAndSettle();
        }
        expect(find.byIcon(Icons.keyboard_arrow_right), findsNothing);
        expect(tester.takeException(), isNull);
        for (final paragraph in tester.renderObjectList<RenderParagraph>(
          find.byType(RichText),
        )) {
          expect(
            paragraph.didExceedMaxLines,
            isFalse,
            reason: paragraph.text.toPlainText(),
          );
        }
      });
    }
  }
}
