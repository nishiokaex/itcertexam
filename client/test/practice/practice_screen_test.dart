import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itcertexam/data/exam_content.dart';
import 'package:itcertexam/data/question.dart';
import 'package:itcertexam/l10n/app_localizations.dart';
import 'package:itcertexam/providers/content_provider.dart';
import 'package:itcertexam/providers/progress_provider.dart';
import 'package:itcertexam/practice/practice_session.dart';
import 'package:itcertexam/screens/practice_screen.dart';
import 'package:itcertexam/theme/app_colors.dart';
import 'package:itcertexam/widgets/home/continue_card.dart';
import 'package:itcertexam/widgets/home/home_header.dart';
import 'package:itcertexam/widgets/practice/choice_row.dart';
import 'package:material_ui/material_ui.dart';

import '../home/fixtures.dart';
import 'fixtures.dart';

/// 1章は2節、2章は1節。全節が未学習なので 1-1 がおすすめ、1-2 はロック中。
final _exam = examWith([2, 1]);
final _questions = questionsFor('c0-s0', 3);

late final ExamContent _realContent;

Future<void> _answer(
  WidgetTester tester, {
  required bool correct,
  List<Question>? questions,
  String lang = 'ja',
}) async {
  final choice = find.text(
    choiceText(questions ?? _questions, lang, correct: correct),
  );
  await tester.ensureVisible(choice);
  await tester.pumpAndSettle();
  await tester.tap(choice);
  await tester.pumpAndSettle();
}

/// 解説の下の「次へ」または「結果を見る」。
Future<void> _next(WidgetTester tester) async {
  await tester.tap(find.byType(FilledButton));
  await tester.pumpAndSettle();
}

Finder _row(String text) =>
    find.ancestor(of: find.text(text), matching: find.byType(ChoiceRow));

/// 選択肢の行に描かれている記号と色。
({String letter, Color fill, Color border}) _look(
  WidgetTester tester,
  String text,
) {
  final material = tester.widget<Material>(
    find.descendant(of: _row(text), matching: find.byType(Material)).first,
  );
  final letter = tester.widget<Text>(
    find.descendant(
      of: find.descendant(of: _row(text), matching: find.byType(LetterBadge)),
      matching: find.byType(Text),
    ),
  );
  return (
    letter: letter.data!,
    fill: material.color!,
    border: (material.shape! as RoundedRectangleBorder).side.color,
  );
}

/// 出ている問題の選択肢の本文（[lang]）と、その行の記号。
Map<String, String> _lettersByChoiceId(
  WidgetTester tester,
  Question q,
  String lang,
) => {
  for (final c in q.choices)
    c.id: _look(tester, c.text.resolve(lang, const [])).letter,
};

void main() {
  setUpAll(() async => _realContent = await loadRealContent());

  group('ホームからの入口', () {
    testWidgets('節ノードをタップすると、その節の演習が始まる', (tester) async {
      await pumpPractice(tester, exam: _exam, questions: _questions);
      expect(find.byType(PracticeScreen), findsOneWidget);
      expect(find.text('1 / 3'), findsOneWidget);
      shownQuestion(_questions, 'ja');
    });

    testWidgets('「続きから」カードでおすすめの節の演習が始まる', (tester) async {
      await pumpHome(tester, overrides: practiceOverrides(_exam, _questions));
      await tester.tap(find.byType(ContinueCard));
      await tester.pumpAndSettle();
      expect(find.text('1 / 3'), findsOneWidget);
    });

    testWidgets('ロック中の節はタップしても開かない', (tester) async {
      await pumpHome(
        tester,
        overrides: practiceOverrides(_exam, questionsFor('c0-s1', 3)),
      );
      await tester.tap(find.text('節0-1'));
      await tester.pumpAndSettle();
      expect(find.byType(PracticeScreen), findsNothing);
    });

    testWidgets('閉じるでホームに戻る', (tester) async {
      await pumpPractice(tester, exam: _exam, questions: _questions);
      await tester.tap(find.byTooltip('閉じる'));
      await tester.pumpAndSettle();
      expect(find.byType(PracticeScreen), findsNothing);
      expect(find.byType(ContinueCard), findsOneWidget);
    });
  });

  group('出題から結果まで', () {
    testWidgets('全問正解: 1問ずつ正解と次へを出し、最後は100%', (tester) async {
      await pumpPractice(tester, exam: _exam, questions: _questions);
      for (var n = 1; n <= 3; n++) {
        expect(find.text('$n / 3'), findsOneWidget);
        expect(
          tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
          isNull,
          reason: '解答前の次へは押せない',
        );
        await _answer(tester, correct: true);
        expect(find.text('正解'), findsOneWidget);
        expect(find.text(n < 3 ? '次へ' : '結果を見る'), findsOneWidget);
        await _next(tester);
      }
      expect(find.text('100%'), findsOneWidget);
      expect(find.text('3問中3問正解'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle), findsNWidgets(3));
      expect(find.byIcon(Icons.cancel), findsNothing);
    });

    testWidgets('最後まで解いてホームに戻ると、進捗とストリークが反映される', (tester) async {
      await pumpHome(
        tester,
        overrides: [
          examContentProvider.overrideWith(
            (ref) async => ExamContent(exam: _exam, questions: _questions),
          ),
          clockProvider.overrideWithValue(() => fixedNow),
        ],
      );
      expect(find.text('0%'), findsNothing);
      await tester.tap(find.byType(ContinueCard));
      await tester.pumpAndSettle();
      for (var n = 1; n <= 3; n++) {
        await _answer(tester, correct: true);
        await _next(tester);
      }
      await tester.tap(find.text('ホームへ戻る'));
      await tester.pumpAndSettle();

      expect(find.text('17%'), findsOneWidget); // 1/6
      expect(find.text('おすすめ'), findsOneWidget);
      expect(find.text('2-1 節1-0'), findsNothing, reason: '次のおすすめは1-2');
      expect(find.text('1-2 節0-1'), findsOneWidget);
      expect(
        find.descendant(of: find.byType(HomeHeader), matching: find.text('1')),
        findsOneWidget,
      );
    });

    testWidgets('一部不正解: 正答率と見直しの✓×に反映する', (tester) async {
      await pumpPractice(tester, exam: _exam, questions: _questions);
      await _answer(tester, correct: false);
      expect(find.text('不正解'), findsOneWidget);
      await _next(tester);
      await _answer(tester, correct: true);
      await _next(tester);
      await _answer(tester, correct: true);
      await _next(tester);

      expect(find.text('67%'), findsOneWidget);
      expect(find.text('3問中2問正解'), findsOneWidget);
      Finder mark(String number, IconData icon) => find.descendant(
        of: find.ancestor(of: find.text(number), matching: find.byType(Row)),
        matching: find.byIcon(icon),
      );
      expect(mark('問1', Icons.cancel), findsOneWidget);
      expect(mark('問2', Icons.check_circle), findsOneWidget);
      expect(mark('問3', Icons.check_circle), findsOneWidget);
    });

    testWidgets('種を変えても、正解の選択肢を選べば正解、他は不正解', (tester) async {
      for (var seed = 0; seed < 5; seed++) {
        // 前の回のルートを残さない。
        await tester.pumpWidget(const SizedBox());
        await pumpPractice(
          tester,
          exam: _exam,
          questions: _questions,
          seed: seed,
        );
        await _answer(tester, correct: true);
        expect(find.text('正解'), findsOneWidget, reason: 'seed $seed');
        await _next(tester);
        await _answer(tester, correct: false);
        expect(find.text('不正解'), findsOneWidget, reason: 'seed $seed');
      }
    });

    testWidgets('実データのおすすめの節を最後まで解ける', (tester) async {
      final questions = _realContent.questions;
      await pumpHome(
        tester,
        overrides: practiceOverrides(_realContent.exam, questions),
      );
      await tester.tap(find.byType(ContinueCard));
      await tester.pumpAndSettle();
      final counter = find.textContaining(RegExp(r'^1 / \d+$'));
      expect(counter, findsOneWidget);
      final total = int.parse(
        (tester.widget<Text>(counter).data!).split(' / ').last,
      );
      for (var n = 1; n <= total; n++) {
        await _answer(tester, correct: true, questions: questions);
        expect(find.text('正解'), findsOneWidget);
        await _next(tester);
      }
      expect(find.text('100%'), findsOneWidget);
      expect(find.text('$total問中$total問正解'), findsOneWidget);
    });
  });

  group('解説', () {
    testWidgets('不正解: 選んだ行は赤と×、正解の行は緑と✓、他は灰色', (tester) async {
      await pumpPractice(tester, exam: _exam, questions: _questions);
      final q = shownQuestion(_questions, 'ja');
      final right = choiceText(_questions, 'ja', correct: true);
      final wrong = choiceText(_questions, 'ja', correct: false);
      await _answer(tester, correct: false);

      expect(_look(tester, wrong).fill, AppColors.incorrectTint);
      expect(_look(tester, wrong).border, AppColors.incorrect);
      expect(
        find.descendant(of: _row(wrong), matching: find.byIcon(Icons.cancel)),
        findsOneWidget,
      );
      expect(_look(tester, right).fill, AppColors.doneTint);
      expect(_look(tester, right).border, AppColors.done);
      expect(
        find.descendant(
          of: _row(right),
          matching: find.byIcon(Icons.check_circle),
        ),
        findsOneWidget,
      );
      for (final c in q.choices) {
        final text = c.text.resolve('ja', const []);
        if (text == right || text == wrong) continue;
        expect(_look(tester, text).fill, AppColors.background);
        expect(_look(tester, text).border, AppColors.choiceBorder);
      }

      expect(find.text('不正解'), findsOneWidget);
      expect(find.text('正解'), findsNothing);
      expect(find.text('解説'), findsOneWidget);
      expect(find.text(q.explanation.resolve('ja', const [])), findsOneWidget);
      expect(find.text('各選択肢の解説'), findsOneWidget);
      for (final c in q.choices) {
        expect(
          find.text(c.explanation.resolve('ja', const [])),
          findsOneWidget,
        );
      }
    });

    testWidgets('正解: 選んだ行は緑で、赤い行は無い', (tester) async {
      await pumpPractice(tester, exam: _exam, questions: _questions);
      final right = choiceText(_questions, 'ja', correct: true);
      await _answer(tester, correct: true);
      expect(_look(tester, right).fill, AppColors.doneTint);
      expect(find.text('正解'), findsOneWidget);
      expect(find.text('不正解'), findsNothing);
      expect(find.byIcon(Icons.cancel), findsNothing);
    });

    testWidgets('解説中は選択肢を押しても変わらない', (tester) async {
      await pumpPractice(tester, exam: _exam, questions: _questions);
      final right = choiceText(_questions, 'ja', correct: true);
      await _answer(tester, correct: false);
      await tester.tap(find.text(right));
      await tester.pumpAndSettle();
      expect(find.text('不正解'), findsOneWidget);
      expect(find.text('1 / 3'), findsOneWidget);
    });
  });

  group('結果', () {
    Future<void> finish(WidgetTester tester) async {
      await pumpPractice(tester, exam: _exam, questions: _questions);
      for (var i = 0; i < 3; i++) {
        await _answer(tester, correct: i != 0);
        await _next(tester);
      }
    }

    testWidgets('見直しの行をタップすると、答え・正解・解説を開閉する', (tester) async {
      await finish(tester);
      expect(find.text('あなたの答え'), findsNothing);

      await tester.tap(find.text('問1'));
      await tester.pumpAndSettle();
      expect(find.text('あなたの答え'), findsOneWidget);
      expect(find.text('正解'), findsOneWidget);
      expect(find.text('解説'), findsOneWidget);
      expect(find.textContaining(RegExp(r'^解説\d$')), findsOneWidget);

      await tester.tap(find.text('問1'));
      await tester.pumpAndSettle();
      expect(find.text('あなたの答え'), findsNothing);
    });

    testWidgets('「もう一度」で同じ節を最初から解き直す', (tester) async {
      await finish(tester);
      await tester.tap(find.text('もう一度'));
      await tester.pumpAndSettle();
      expect(find.byType(PracticeScreen), findsOneWidget);
      expect(find.text('1 / 3'), findsOneWidget);
      expect(find.text('見直し'), findsNothing);
      shownQuestion(_questions, 'ja');

      await tester.tap(find.byTooltip('閉じる'));
      await tester.pumpAndSettle();
      expect(find.byType(ContinueCard), findsOneWidget, reason: '置き換えなので1回で戻る');
    });

    testWidgets('「ホームへ戻る」でホームに戻る', (tester) async {
      await finish(tester);
      await tester.tap(find.text('ホームへ戻る'));
      await tester.pumpAndSettle();
      expect(find.byType(PracticeScreen), findsNothing);
      expect(find.byType(ContinueCard), findsOneWidget);
    });
  });

  testWidgets('問題が0問の節は準備中を出し、閉じるだけ置く', (tester) async {
    await pumpPractice(
      tester,
      exam: _exam,
      questions: questionsFor('c1-s0', 3),
    );
    expect(find.text('この節の問題は準備中です'), findsOneWidget);
    expect(find.text('English'), findsNothing);
    expect(find.byType(FilledButton), findsNothing);
    await tester.tap(find.byTooltip('閉じる'));
    await tester.pumpAndSettle();
    expect(find.byType(PracticeScreen), findsNothing);
  });

  testWidgets('読み込みに失敗したら再試行できる', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          examContentProvider.overrideWith((ref) async {
            if (calls++ == 0) throw Exception('load failed');
            return ExamContent(exam: _exam, questions: _questions);
          }),
        ],
        retry: (_, _) => null,
        child: MaterialApp(
          locale: const Locale('ja'),
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const PracticeScreen(target: SectionTarget('c0-s0')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('読み込めませんでした'), findsOneWidget);
    await tester.tap(find.text('再試行'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 3'), findsOneWidget);
  });

  group('日英の切り替え', () {
    testWidgets('出題中に切り替えても、選択肢の順と進み具合を保つ', (tester) async {
      await pumpPractice(tester, exam: _exam, questions: _questions);
      await _answer(tester, correct: true);
      await _next(tester);
      final q = shownQuestion(_questions, 'ja');
      final before = _lettersByChoiceId(tester, q, 'ja');

      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      expect(find.text(q.question.resolve('en', const [])), findsOneWidget);
      expect(find.text('2 / 3'), findsOneWidget);
      expect(_lettersByChoiceId(tester, q, 'en'), before);
      expect(find.text('問題1'), findsNothing, reason: '日本語の本文が残らない');
    });

    testWidgets('解説中に切り替えても、選択・選択肢の順・進み具合を保つ', (tester) async {
      await pumpPractice(tester, exam: _exam, questions: _questions);
      await _answer(tester, correct: true);
      await _next(tester);
      final q = shownQuestion(_questions, 'ja');
      final wrong = q.choices.firstWhere((c) => !q.answerIds.contains(c.id));
      await _answer(tester, correct: false);
      final before = _lettersByChoiceId(tester, q, 'ja');

      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      expect(find.text('2 / 3'), findsOneWidget);
      expect(find.text('Incorrect'), findsOneWidget);
      expect(find.text('Next'), findsOneWidget);
      expect(_lettersByChoiceId(tester, q, 'en'), before);
      final selected = _look(tester, wrong.text.resolve('en', const []));
      expect(selected.fill, AppColors.incorrectTint);
      expect(find.text(q.explanation.resolve('en', const [])), findsOneWidget);

      await tester.tap(find.text('日本語'));
      await tester.pumpAndSettle();
      expect(find.text('不正解'), findsOneWidget);
      expect(_lettersByChoiceId(tester, q, 'ja'), before);
    });

    testWidgets('結果で切り替えても、正答率と見直しを保つ', (tester) async {
      await pumpPractice(tester, exam: _exam, questions: _questions);
      for (var i = 0; i < 3; i++) {
        await _answer(tester, correct: i == 0);
        await _next(tester);
      }
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      expect(find.text('33%'), findsOneWidget);
      expect(find.text('1 of 3 correct'), findsOneWidget);
      expect(find.text('Review answers'), findsOneWidget);
    });
  });

  testWidgets('タップ領域は44×44以上', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpPractice(tester, exam: _exam, questions: _questions);

    void check(Map<String, Finder> targets) {
      for (final MapEntry(:key, :value) in targets.entries) {
        final size = tester.getSize(value);
        expect(size.width, greaterThanOrEqualTo(44), reason: key);
        expect(size.height, greaterThanOrEqualTo(44), reason: key);
      }
    }

    check({
      'close': find.widgetWithIcon(IconButton, Icons.close),
      'language': find.widgetWithText(TextButton, 'English'),
      'choice': find.byType(ChoiceRow).first,
    });
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));

    for (var i = 0; i < 3; i++) {
      await _answer(tester, correct: true);
      check({'next': find.byType(FilledButton)});
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await _next(tester);
    }

    check({
      'review row': find
          .ancestor(of: find.text('問1'), matching: find.byType(InkWell))
          .first,
      'retry': find.widgetWithText(FilledButton, 'もう一度'),
      'home': find.widgetWithText(OutlinedButton, 'ホームへ戻る'),
    });
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    semantics.dispose();
  });

  for (final lang in ['ja', 'en']) {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('実データの文で、幅390ではみ出さない（$lang、文字$scale倍）', (tester) async {
        final questions = realQuestionsIn(_realContent, 'c0-s0');
        await pumpPractice(
          tester,
          exam: _exam,
          questions: questions,
          lang: lang,
          textScale: scale,
        );
        for (var i = 0; i < questions.length; i++) {
          expect(tester.takeException(), isNull);
          await _answer(
            tester,
            correct: i.isEven,
            questions: questions,
            lang: lang,
          );
          expect(tester.takeException(), isNull);
          await _next(tester);
        }
        for (var n = 1; n <= questions.length; n++) {
          final row = find.text(lang == 'ja' ? '問$n' : 'Q$n');
          await tester.scrollUntilVisible(row, 100);
          await tester.tap(row);
          await tester.pumpAndSettle();
        }
        expect(tester.takeException(), isNull);
      });
    }
  }
}
