import 'package:flutter_test/flutter_test.dart';
import 'package:itcertexam/data/exam_content.dart';
import 'package:material_ui/material_ui.dart';

import '../home/fixtures.dart';
import 'fixtures.dart';

/// 解答後に「次へ」を連打しても、次の問題が読む前に解答されない。
final _exam = examWith([2, 1]);
late final ExamContent _real;

void main() {
  setUpAll(() async => _real = await loadRealContent());

  for (final scale in [1.0, 1.3, 2.0]) {
    for (final lang in ['ja', 'en']) {
      testWidgets('「次へ」の連打で次の問題を解答しない ($lang x$scale)', (tester) async {
        final questions = realQuestionsIn(_real, 'c0-s0');
        await pumpPractice(
          tester,
          exam: _exam,
          questions: questions,
          lang: lang,
          textScale: scale,
        );
        final choice = find.text(choiceText(questions, lang, correct: false));
        await tester.ensureVisible(choice);
        await tester.pumpAndSettle();
        await tester.tap(choice);
        await tester.pumpAndSettle();
        final next = find.byType(FilledButton);
        final at = tester.getCenter(next);
        await tester.tapAt(at); // 1st tap: 次へ
        await tester.pump(const Duration(milliseconds: 150));
        await tester.tapAt(at); // 2nd tap of a double tap, same spot
        await tester.pumpAndSettle();
        expect(find.text('2 / 5'), findsOneWidget);
        expect(
          tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
          isNull,
          reason: '2問目は解答待ちのまま',
        );
      });
    }
  }
}
