import 'package:flutter_test/flutter_test.dart';
import 'package:itcertexam/practice/practice_session.dart';
import 'package:itcertexam/progress/answer_history.dart';

import 'fixtures.dart';

PracticeRecord _record(int answers, {int minute = 0}) => PracticeRecord(
  finishedAt: DateTime.utc(2026, 12, 8, 0, minute),
  kind: PracticeKind.section,
  answers: [
    for (var i = 0; i < answers; i++)
      AnswerRecord(questionId: 'q$i', choiceId: 'a', isCorrect: true),
  ],
);

int _total(AnswerHistory history) =>
    history.records.fold(0, (sum, r) => sum + r.answers.length);

void main() {
  test('演習の結果から、選んだ選択肢と正誤を解いた順に作る', () {
    final record = PracticeRecord.of(
      target: const SectionTarget('s'),
      answers: scoreOf(1, 2),
      finishedAt: DateTime(2026, 12, 8, 12),
    );
    expect(record.finishedAt.isUtc, isTrue);
    expect(record.finishedAt, DateTime(2026, 12, 8, 12).toUtc());
    expect(
      [for (final a in record.answers) (a.questionId, a.choiceId, a.isCorrect)],
      [('s#1', 'a', true), ('s#2', 'a', false)],
    );
  });

  test('演習の対象が種類になる', () {
    for (final (target, kind) in [
      (const SectionTarget('s'), PracticeKind.section),
      (const WrongTarget(), PracticeKind.wrong),
      (const DueTarget(), PracticeKind.due),
      (const BookmarkTarget(), PracticeKind.bookmark),
      (const BookmarkTarget('s#1'), PracticeKind.bookmark),
    ]) {
      final record = PracticeRecord.of(
        target: target,
        answers: scoreOf(1, 1),
        finishedAt: DateTime(2026, 12, 8),
      );
      expect(record.kind, kind);
    }
  });

  test('上限ちょうどまでは消さず、超えたら古い演習から演習ごと消す', () {
    const max = AnswerHistory.maxAnswers;
    var history = AnswerHistory([_record(10), _record(max - 20, minute: 1)]);
    history = history.add(_record(10, minute: 2));
    expect(history.records, hasLength(3));
    expect(_total(history), max);

    history = history.add(_record(1, minute: 3));
    expect([for (final r in history.records) r.finishedAt.minute], [1, 2, 3]);
    expect(_total(history), max - 9);
  });

  test('加えても元の記録は変わらない', () {
    final before = AnswerHistory([_record(1)]);
    before.add(_record(1));
    expect(before.records, hasLength(1));
  });
}
