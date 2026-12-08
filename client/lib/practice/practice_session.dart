import 'dart:math';

import '../data/question.dart';

/// 1回の演習で出す問題の最大数。
const practiceQuestionLimit = 10;

/// 出題する問題と、その回の選択肢の並び（選択肢IDの順）。
class PracticeItem {
  const PracticeItem({required this.question, required this.choiceOrder});

  final Question question;
  final List<String> choiceOrder;

  /// 表示順の選択肢。
  List<Choice> get choices => [
    for (final id in choiceOrder)
      question.choices.firstWhere((choice) => choice.id == id),
  ];

  bool isAnswer(String choiceId) => question.answerIds.contains(choiceId);
}

/// 解答。正誤は選んだ選択肢のIDで決める（表示位置は使わない）。
class Answer {
  const Answer({required this.item, required this.selectedChoiceId});

  final PracticeItem item;
  final String selectedChoiceId;

  bool get isCorrect => item.isAnswer(selectedChoiceId);
}

/// 演習の状態。出題 → 解説 → （次の出題 → …）→ 結果。
/// 状態に無い操作はメソッドが無いので呼べない。
sealed class PracticeState {
  const PracticeState();
}

/// 出題中。現在の問題は items[done.length]。
final class Asking extends PracticeState {
  const Asking({required this.items, required this.done})
    : assert(done.length < items.length);

  final List<PracticeItem> items;
  final List<Answer> done;

  PracticeItem get current => items[done.length];

  Explaining select(String choiceId) {
    assert(current.choiceOrder.contains(choiceId));
    return Explaining(
      items: items,
      done: done,
      current: Answer(item: current, selectedChoiceId: choiceId),
    );
  }
}

/// 解説中。解答済みの現在の問題を見ている。
final class Explaining extends PracticeState {
  const Explaining({
    required this.items,
    required this.done,
    required this.current,
  }) : assert(done.length < items.length);

  final List<PracticeItem> items;
  final List<Answer> done;
  final Answer current;

  bool get isLast => done.length + 1 == items.length;

  PracticeState next() {
    final answers = [...done, current];
    return isLast
        ? Finished(answers: answers)
        : Asking(items: items, done: answers);
  }
}

final class Finished extends PracticeState {
  const Finished({required this.answers});

  /// 全問分。
  final List<Answer> answers;

  int get correctCount => answers.where((a) => a.isCorrect).length;

  /// 正答率（%、四捨五入）。
  int get percent => (correctCount * 100 / answers.length).round();
}

/// 演習の対象。値として等しければ同じ演習の要求になる。
sealed class PracticeTarget {
  const PracticeTarget();
}

/// 節の単一選択問題。結果は習熟度などに記録する。
final class SectionTarget extends PracticeTarget {
  const SectionTarget(this.sectionId);

  final String sectionId;

  @override
  bool operator ==(Object other) =>
      other is SectionTarget && other.sectionId == sectionId;

  @override
  int get hashCode => Object.hash(SectionTarget, sectionId);
}

/// 間違えたままの問題。
final class WrongTarget extends PracticeTarget {
  const WrongTarget();

  @override
  bool operator ==(Object other) => other is WrongTarget;

  @override
  int get hashCode => (WrongTarget).hashCode;
}

/// 復習時期の節の問題。
final class DueTarget extends PracticeTarget {
  const DueTarget();

  @override
  bool operator ==(Object other) => other is DueTarget;

  @override
  int get hashCode => (DueTarget).hashCode;
}

/// ブックマークした問題。[questionId] があればその1問だけ。
final class BookmarkTarget extends PracticeTarget {
  const BookmarkTarget([this.questionId]);

  final String? questionId;

  @override
  bool operator ==(Object other) =>
      other is BookmarkTarget && other.questionId == questionId;

  @override
  int get hashCode => Object.hash(BookmarkTarget, questionId);
}

/// [questions] をシャッフルして先頭 [limit] 問を取り、各問の選択肢もシャッフルする。
/// 問題が0問なら null。
Asking? startPractice(
  List<Question> questions, {
  required int seed,
  int limit = practiceQuestionLimit,
}) {
  final random = Random(seed);
  final picked = [...questions]..shuffle(random);
  if (picked.isEmpty) return null;
  return Asking(
    items: [
      for (final q in picked.take(limit))
        PracticeItem(
          question: q,
          choiceOrder: [for (final c in q.choices) c.id]..shuffle(random),
        ),
    ],
    done: const [],
  );
}
