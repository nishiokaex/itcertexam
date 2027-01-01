import '../practice/practice_session.dart';

/// 演習の種類。名前は保存データに使うので変えない。
enum PracticeKind { section, wrong, due, bookmark }

/// 1問の解答。正誤は解いた時点のもの。
class AnswerRecord {
  const AnswerRecord({
    required this.questionId,
    required this.choiceId,
    required this.isCorrect,
  });

  final String questionId;
  final String choiceId;
  final bool isCorrect;
}

/// 最後まで解いた1回の演習。
class PracticeRecord {
  const PracticeRecord({
    required this.finishedAt,
    required this.kind,
    required this.answers,
  });

  factory PracticeRecord.of({
    required PracticeTarget target,
    required List<Answer> answers,
    required DateTime finishedAt,
  }) => PracticeRecord(
    finishedAt: finishedAt.toUtc(),
    kind: switch (target) {
      SectionTarget() => PracticeKind.section,
      WrongTarget() => PracticeKind.wrong,
      DueTarget() => PracticeKind.due,
      BookmarkTarget() => PracticeKind.bookmark,
    },
    answers: [
      for (final a in answers)
        AnswerRecord(
          questionId: a.item.question.id,
          choiceId: a.selectedChoiceId,
          isCorrect: a.isCorrect,
        ),
    ],
  );

  /// UTC。
  final DateTime finishedAt;
  final PracticeKind kind;

  /// 解いた順。
  final List<AnswerRecord> answers;
}

/// 1試験の解答の記録。不変。
class AnswerHistory {
  const AnswerHistory([this.records = const []]);

  static const empty = AnswerHistory();

  /// 残す解答の数。保存のたびに全体を書き直すので、大きさを抑える。
  static const maxAnswers = 10000;

  /// 古い順。
  final List<PracticeRecord> records;

  /// [record] を加える。[maxAnswers] を超えたら、古い演習から演習ごと消す。
  AnswerHistory add(PracticeRecord record) {
    final next = [...records, record];
    var total = next.fold(0, (sum, r) => sum + r.answers.length);
    var start = 0;
    while (total > maxAnswers && start < next.length - 1) {
      total -= next[start].answers.length;
      start++;
    }
    return AnswerHistory(next.sublist(start));
  }
}
