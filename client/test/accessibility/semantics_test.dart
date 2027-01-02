import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itcertexam/data/exam_content.dart';
import 'package:itcertexam/data/question.dart';
import 'package:itcertexam/progress/day.dart';
import 'package:itcertexam/providers/content_provider.dart';
import 'package:itcertexam/providers/progress_provider.dart';
import 'package:itcertexam/widgets/home/chapter_tile.dart';
import 'package:itcertexam/widgets/home/section_node.dart';
import 'package:itcertexam/widgets/practice/choice_row.dart';
import 'package:itcertexam/widgets/review/review_group_row.dart';
import 'package:material_ui/material_ui.dart';

import '../home/fixtures.dart';
import '../practice/fixtures.dart';
import '../profile/fixtures.dart' show pumpProfile;
import '../review/fixtures.dart' show pumpReview;

late final ExamContent _content;
late final List<Question> _questions;

SemanticsNode _node(WidgetTester tester, Finder finder) =>
    tester.getSemantics(finder);

String _label(WidgetTester tester, Finder finder) =>
    _node(tester, finder).getSemanticsData().label;

Future<void> _pumpSeededHome(WidgetTester tester, String lang) => pumpHome(
  tester,
  lang: lang,
  height: 3000,
  saved: {
    _content.exam.id: seededProgress(_content.exam, const Day(2026, 12, 8)),
  },
  streak: seededStreak(const Day(2026, 12, 8)),
  overrides: [
    examContentProvider.overrideWith((ref) async => _content),
    clockProvider.overrideWithValue(() => fixedNow),
  ],
);

/// 節の読み上げに使う「1-1 節名」。
String _name(int chapter, int section, String lang) {
  final exam = _content.exam;
  final title = exam.chapters[chapter].sections[section].title.resolve(
    lang,
    exam.languages,
  );
  return '${chapter + 1}-${section + 1} $title';
}

void main() {
  setUpAll(() async {
    _content = await loadRealContent();
    _questions = realQuestionsIn(
      _content,
      _content.exam.chapters.first.sections.first.id,
    );
  });

  group('ホーム', () {
    for (final lang in ['ja', 'en']) {
      testWidgets('ストリークは数字だけでなく「連続N日」と読む（$lang）', (tester) async {
        final semantics = tester.ensureSemantics();
        await _pumpSeededHome(tester, lang);
        expect(
          find.bySemanticsLabel(lang == 'ja' ? '連続3日' : '3-day streak'),
          findsOneWidget,
        );
        semantics.dispose();
      });
    }

    testWidgets('章は、章名、進捗率、バッジ、開閉の状態を読む（ja）', (tester) async {
      final semantics = tester.ensureSemantics();
      await _pumpSeededHome(tester, 'ja');
      // 章の行（タップ領域）のノード。
      Finder row(int i) => find
          .descendant(
            of: find.byType(ChapterTile).at(i),
            matching: find.byType(InkWell),
          )
          .first;

      // 1章はバッジ獲得で閉じている。2章は取り組み中で開いている。
      final first = _node(tester, row(0));
      expect(
        first,
        isSemantics(
          isButton: true,
          hasExpandedState: true,
          isExpanded: false,
          hasTapAction: true,
        ),
      );
      expect(first.getSemanticsData().label, contains('バッジ獲得済み'));
      expect(first.getSemanticsData().label, contains('75%'));
      expect(
        _node(tester, row(1)),
        isSemantics(hasExpandedState: true, isExpanded: true),
      );
      expect(_label(tester, row(1)), isNot(contains('バッジ獲得済み')));

      await tester.tap(row(0));
      await tester.pumpAndSettle();
      expect(
        _node(tester, row(0)),
        isSemantics(hasExpandedState: true, isExpanded: true),
      );
      semantics.dispose();
    });

    for (final lang in ['ja', 'en']) {
      testWidgets('節ノードは、節名、習熟度、状態を1つの文で読む（$lang）', (tester) async {
        final semantics = tester.ensureSemantics();
        await _pumpSeededHome(tester, lang);
        await tester.tap(find.byType(ChapterTile).first);
        await tester.pumpAndSettle();
        final nodes = find.byType(SectionNode);
        String at(int i) => _label(tester, nodes.at(i));

        final mastery = lang == 'ja' ? '習熟度' : 'Mastery';
        final review = lang == 'ja' ? '復習時期' : 'Review due';
        final locked = lang == 'ja' ? '未解放' : 'Locked';
        final recommended = lang == 'ja' ? 'おすすめ' : 'Recommended';
        // 1章（習熟度 3,3,2,1）、2章（1 で復習時期、おすすめ、ロック、ロック）。
        expect(at(0), '${_name(0, 0, lang)}, $mastery 3/3');
        expect(at(1), '${_name(0, 1, lang)}, $mastery 3/3');
        expect(at(2), '${_name(0, 2, lang)}, $mastery 2/3');
        expect(at(3), '${_name(0, 3, lang)}, $mastery 1/3');
        expect(at(4), '${_name(1, 0, lang)}, $mastery 1/3, $review');
        expect(at(5), '${_name(1, 1, lang)}, $recommended');
        expect(at(6), '${_name(1, 2, lang)}, $locked');

        expect(
          _node(tester, nodes.at(0)),
          isSemantics(isButton: true, hasEnabledState: true, isEnabled: true),
        );
        expect(
          _node(tester, nodes.at(6)),
          isSemantics(isButton: true, hasEnabledState: true, isEnabled: false),
        );
        semantics.dispose();
      });
    }

    testWidgets('下部ナビは、ラベルと選択中の状態を読む', (tester) async {
      final semantics = tester.ensureSemantics();
      await _pumpSeededHome(tester, 'ja');
      final home = tester.getSemantics(
        find.widgetWithText(NavigationDestination, 'ホーム'),
      );
      final review = tester.getSemantics(
        find.widgetWithText(NavigationDestination, '復習'),
      );
      expect(home.getSemanticsData().label, contains('ホーム'));
      expect(home, isSemantics(isSelected: true, isButton: true));
      expect(review.getSemanticsData().label, contains('復習'));
      expect(review, isSemantics(isSelected: false, isButton: true));
      semantics.dispose();
    });
  });

  group('演習', () {
    Future<void> start(WidgetTester tester, String lang) => pumpPractice(
      tester,
      exam: _content.exam,
      questions: _questions,
      lang: lang,
    );

    testWidgets('上部の操作は動作を表すラベルで読み、進捗は「N問中M問目」と読む（ja）', (tester) async {
      final semantics = tester.ensureSemantics();
      await start(tester, 'ja');
      // IconButton の tooltip は、読み上げでは名前になる。
      for (final (finder, name) in [
        (find.widgetWithIcon(IconButton, Icons.close), '閉じる'),
        (find.widgetWithIcon(IconButton, Icons.flag_outlined), 'ブックマークする'),
      ]) {
        final node = _node(tester, finder);
        expect(node.getSemanticsData().tooltip, name);
        expect(node, isSemantics(isButton: true, hasTapAction: true));
      }
      expect(find.bySemanticsLabel('表示言語をEnglishに切り替える'), findsOneWidget);
      expect(find.bySemanticsLabel('5問中1問目'), findsOneWidget);
      expect(find.bySemanticsLabel('1 / 5'), findsNothing);
      semantics.dispose();
    });

    testWidgets('上部の操作は英語でも英語で読む', (tester) async {
      final semantics = tester.ensureSemantics();
      await start(tester, 'en');
      expect(
        _node(
          tester,
          find.widgetWithIcon(IconButton, Icons.close),
        ).getSemanticsData().tooltip,
        'Close',
      );
      expect(find.bySemanticsLabel('Switch language to 日本語'), findsOneWidget);
      expect(find.bySemanticsLabel('Question 1 of 5'), findsOneWidget);
      semantics.dispose();
    });

    for (final lang in ['ja', 'en']) {
      testWidgets('選択肢は、解答前は文だけ、解答後は正誤と「あなたの答え」を読む（$lang）', (tester) async {
        final semantics = tester.ensureSemantics();
        await start(tester, lang);
        final correctWord = lang == 'ja' ? '正解' : 'Correct';
        final incorrectWord = lang == 'ja' ? '不正解' : 'Incorrect';
        final yours = lang == 'ja' ? 'あなたの答え' : 'Your answer';
        final next = lang == 'ja' ? '次へ' : 'Next';

        final rows = find.byType(ChoiceRow);
        final before = [for (var i = 0; i < 4; i++) _label(tester, rows.at(i))];
        for (final (i, label) in before.indexed) {
          expect(label, startsWith('${choiceLetter(i)}. '));
          expect(label, isNot(contains(correctWord)));
          expect(
            _node(tester, rows.at(i)),
            isSemantics(isButton: true, hasTapAction: true),
          );
        }
        // まだ押せない「次へ」は読ませない。
        expect(find.bySemanticsLabel(next), findsNothing);

        final wrong = choiceText(_questions, lang, correct: false);
        final right = choiceText(_questions, lang, correct: true);
        await tester.tap(find.text(wrong));
        await tester.pumpAndSettle();

        final wrongLabel = _label(
          tester,
          find.ancestor(of: find.text(wrong), matching: find.byType(ChoiceRow)),
        );
        final rightLabel = _label(
          tester,
          find.ancestor(of: find.text(right), matching: find.byType(ChoiceRow)),
        );
        expect(wrongLabel, endsWith('$incorrectWord, $yours'));
        expect(rightLabel, endsWith(correctWord));
        expect(rightLabel, isNot(contains(yours)));
        expect(
          _node(
            tester,
            find.ancestor(
              of: find.text(wrong),
              matching: find.byType(ChoiceRow),
            ),
          ),
          isSemantics(isSelected: true, isButton: false),
        );
        expect(find.bySemanticsLabel(next), findsOneWidget);
        semantics.dispose();
      });

      testWidgets('解答の直後に、正誤を liveRegion で知らせる（$lang）', (tester) async {
        final semantics = tester.ensureSemantics();
        await start(tester, lang);
        final correctWord = lang == 'ja' ? '正解' : 'Correct';
        final incorrectWord = lang == 'ja' ? '不正解' : 'Incorrect';

        await tester.tap(
          find.text(choiceText(_questions, lang, correct: false)),
        );
        await tester.pumpAndSettle();
        // 帯の文言と同じ「不正解」を、liveRegion のノードとして1つだけ持つ。
        var live = find.semantics.byPredicate(
          (node) => node.getSemanticsData().flagsCollection.isLiveRegion,
        );
        expect(live, findsOneWidget);
        expect(live.evaluate().single.label, incorrectWord);

        await tester.tap(find.byType(FilledButton));
        await tester.pumpAndSettle();
        await tester.tap(
          find.text(choiceText(_questions, lang, correct: true)),
        );
        await tester.pumpAndSettle();
        live = find.semantics.byPredicate(
          (node) => node.getSemanticsData().flagsCollection.isLiveRegion,
        );
        expect(live.evaluate().single.label, correctWord);
        semantics.dispose();
      });
    }

    testWidgets('各選択肢の解説は、記号と正誤を先に読む（ja）', (tester) async {
      final semantics = tester.ensureSemantics();
      await start(tester, 'ja');
      await tester.tap(find.text(choiceText(_questions, 'ja', correct: false)));
      await tester.pumpAndSettle();
      final badges = find.byType(LetterBadge);
      // 問題の選択肢4つのあとに、解説の4つ。
      final spoken = [for (var i = 4; i < 8; i++) _label(tester, badges.at(i))];
      String head(String l) => l.split('\n').first;
      expect(spoken.where((l) => head(l).endsWith(', 正解')).length, 1);
      expect(spoken.where((l) => head(l).endsWith(', 不正解')).length, 1);
      semantics.dispose();
    });
  });

  group('復習', () {
    testWidgets('「解く」は区分名を読み、0問なら使えない（ja）', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpReview(tester, height: 3000);
      final solve = find.descendant(
        of: find.byType(ReviewGroupRow),
        matching: find.byType(FilledButton),
      );
      expect(
        _node(tester, solve.at(0)),
        isSemantics(
          label: '間違えた問題を解く',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      expect(_label(tester, solve.at(1)), '復習時期の節を解く');
      for (final flag in find.byTooltip('ブックマークを外す').evaluate()) {
        expect(
          tester
              .getSemantics(find.byElementPredicate((e) => e == flag))
              .getSemanticsData()
              .tooltip,
          'ブックマークを外す',
        );
      }
      expect(find.byTooltip('ブックマークを外す'), findsNWidgets(2));
      semantics.dispose();
    });

    testWidgets('0問の「解く」は使えない状態で読む（en）', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpReview(tester, lang: 'en', empty: true, height: 3000);
      final solve = find.descendant(
        of: find.byType(ReviewGroupRow),
        matching: find.byType(FilledButton),
      );
      expect(
        _node(tester, solve.at(0)),
        isSemantics(
          label: 'Solve Missed questions',
          hasEnabledState: true,
          isEnabled: false,
        ),
      );
      semantics.dispose();
    });
  });

  group('プロフィール', () {
    testWidgets('章バッジは、章名と獲得の状態を1つの文で読む（ja）', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpProfile(tester, height: 3000);
      expect(find.bySemanticsLabel(RegExp(r'^1\. .*\n獲得済み$')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'^2\. .*\n未獲得$')), findsOneWidget);
      semantics.dispose();
    });
  });

  group('タップ領域と読み上げのラベル（文字2.0倍）', () {
    Future<void> expectGuidelines(WidgetTester tester) async {
      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    }

    testWidgets('ホーム', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpHome(
        tester,
        textScale: 2,
        height: 3000,
        overrides: [
          examContentProvider.overrideWith((ref) async => _content),
          clockProvider.overrideWithValue(() => fixedNow),
        ],
      );
      await expectGuidelines(tester);
      semantics.dispose();
    });

    testWidgets('演習の出題、解説、結果', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpPractice(
        tester,
        exam: _content.exam,
        questions: _questions,
        textScale: 2,
        height: 1600,
      );
      await expectGuidelines(tester);
      for (var i = 0; i < _questions.length; i++) {
        await tester.tap(
          find.text(choiceText(_questions, 'ja', correct: false)),
        );
        await tester.pumpAndSettle();
        await expectGuidelines(tester);
        await tester.tap(find.byType(FilledButton));
        await tester.pumpAndSettle();
      }
      await expectGuidelines(tester);
      semantics.dispose();
    });

    testWidgets('復習', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpReview(tester, textScale: 2, height: 3000);
      await expectGuidelines(tester);
      semantics.dispose();
    });

    testWidgets('プロフィール', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpProfile(tester, textScale: 2, height: 3000);
      await expectGuidelines(tester);
      semantics.dispose();
    });
  });
}
