import 'package:flutter_test/flutter_test.dart';
import 'package:itcertexam/data/question.dart';
import 'package:itcertexam/practice/practice_session.dart';

import 'fixtures.dart';

String correctId(PracticeItem item) => item.question.answerIds.single;

String wrongId(PracticeItem item) =>
    item.choiceOrder.firstWhere((id) => id != correctId(item));

/// [correct] が true の問題は正解を、それ以外は不正解を選んで最後まで進める。
Finished play(Asking start, bool Function(int index) correct) {
  PracticeState state = start;
  while (state is! Finished) {
    final asking = state as Asking;
    final item = asking.current;
    final index = asking.done.length;
    state = asking
        .select(correct(index) ? correctId(item) : wrongId(item))
        .next();
  }
  return state;
}

List<String> questionIds(Asking state) => [
  for (final item in state.items) item.question.id,
];

void main() {
  group('startPractice', () {
    test('節の問題が10問を超えれば、重複なしで10問を出す', () {
      final state = startPractice(
        questionsFor('s', 15),
        sectionId: 's',
        seed: 0,
      )!;
      expect(state.items, hasLength(practiceQuestionLimit));
      expect(questionIds(state).toSet(), hasLength(practiceQuestionLimit));
      expect(state.done, isEmpty);
    });

    test('10問未満なら全問を1回ずつ出す', () {
      final questions = questionsFor('s', 4);
      final state = startPractice(questions, sectionId: 's', seed: 0)!;
      expect(questionIds(state), unorderedEquals(questions.map((q) => q.id)));
    });

    test('節の問題が0問なら null', () {
      expect(
        startPractice(questionsFor('other', 3), sectionId: 's', seed: 0),
        isNull,
      );
      expect(startPractice(const [], sectionId: 's', seed: 0), isNull);
    });

    test('他の節の問題と複数選択問題は出さない', () {
      final questions = [
        ...questionsFor('s', 2),
        ...questionsFor('other', 3),
        ...questionsFor('m', 2, type: QuestionType.multiple).map(
          (q) => Question(
            id: 'multi-${q.id}',
            sectionId: 's',
            type: q.type,
            question: q.question,
            choices: q.choices,
            answerIds: q.answerIds,
            explanation: q.explanation,
            references: q.references,
          ),
        ),
      ];
      final state = startPractice(questions, sectionId: 's', seed: 0)!;
      expect(questionIds(state), unorderedEquals(['s#1', 's#2']));
    });

    test('同じ種なら問題と選択肢が同じ順になる', () {
      final questions = questionsFor('s', 15);
      final a = startPractice(questions, sectionId: 's', seed: 7)!;
      final b = startPractice(questions, sectionId: 's', seed: 7)!;
      expect(questionIds(a), questionIds(b));
      expect(
        [for (final item in a.items) item.choiceOrder],
        [for (final item in b.items) item.choiceOrder],
      );
    });

    test('種が変われば問題と選択肢の順が変わる', () {
      final questions = questionsFor('s', 15);
      final runs = [
        for (var seed = 0; seed < 10; seed++)
          startPractice(questions, sectionId: 's', seed: seed)!,
      ];
      expect({for (final run in runs) questionIds(run).join(',')}.length, 10);
      expect(
        {for (final run in runs) run.items.first.choiceOrder.join()}.length,
        greaterThan(1),
      );
    });

    test('各問の選択肢は元の選択肢の並べ替え', () {
      final state = startPractice(
        questionsFor('s', 10),
        sectionId: 's',
        seed: 3,
      )!;
      for (final item in state.items) {
        expect(item.choiceOrder, unorderedEquals(choiceIds));
        expect(item.choiceOrder, hasLength(choiceIds.length));
        expect(
          [for (final c in item.choices) c.id],
          item.choiceOrder,
          reason: '表示順の選択肢は choiceOrder の順',
        );
      }
    });
  });

  group('正誤判定', () {
    test('選択肢をシャッフルしても、正解のIDを選べば正解、他は不正解（種0〜49）', () {
      final questions = questionsFor('s', 8);
      for (var seed = 0; seed < 50; seed++) {
        final start = startPractice(questions, sectionId: 's', seed: seed)!;
        for (final item in start.items) {
          final asking = Asking(items: [item], done: const []);
          for (final id in item.choiceOrder) {
            final expected = item.question.answerIds.contains(id);
            expect(
              asking.select(id).current.isCorrect,
              expected,
              reason: 'seed $seed, ${item.question.id}, choice $id',
            );
          }
        }
      }
    });
  });

  group('遷移', () {
    test('出題 → 解説 → 次の出題 → … → 結果', () {
      final start = startPractice(
        questionsFor('s', 3),
        sectionId: 's',
        seed: 1,
      )!;
      final first = start.current;

      final explaining = start.select(wrongId(first));
      expect(explaining.current.item, same(first));
      expect(explaining.current.selectedChoiceId, wrongId(first));
      expect(explaining.current.isCorrect, isFalse);
      expect(explaining.isLast, isFalse);

      final second = explaining.next();
      expect(second, isA<Asking>());
      second as Asking;
      expect(second.done, hasLength(1));
      expect(second.current, same(start.items[1]));

      final third = second.select(correctId(second.current)).next() as Asking;
      final last = third.select(correctId(third.current));
      expect(last.isLast, isTrue);

      final finished = last.next();
      expect(finished, isA<Finished>());
      finished as Finished;
      expect([for (final a in finished.answers) a.item], start.items);
      expect(
        [for (final a in finished.answers) a.isCorrect],
        [false, true, true],
      );
      expect(finished.correctCount, 2);
    });

    test('1問の演習は解説の次が結果', () {
      final start = startPractice(
        questionsFor('s', 1),
        sectionId: 's',
        seed: 0,
      )!;
      final explaining = start.select(correctId(start.current));
      expect(explaining.isLast, isTrue);
      expect(explaining.next(), isA<Finished>());
    });
  });

  group('正答率', () {
    for (final (total, correct, percent) in [
      (3, 3, 100),
      (3, 0, 0),
      (3, 2, 67),
      (3, 1, 33),
      (6, 1, 17),
      (8, 1, 13),
      (10, 7, 70),
    ]) {
      test('$total問中$correct問正解は$percent%', () {
        final start = startPractice(
          questionsFor('s', total),
          sectionId: 's',
          seed: 0,
        )!;
        final finished = play(start, (i) => i < correct);
        expect(finished.answers, hasLength(total));
        expect(finished.correctCount, correct);
        expect(finished.percent, percent);
      });
    }
  });
}
