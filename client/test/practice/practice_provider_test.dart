import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itcertexam/data/exam_content.dart';
import 'package:itcertexam/data/question.dart';
import 'package:itcertexam/progress/day.dart';
import 'package:itcertexam/progress/exam_progress.dart';
import 'package:itcertexam/practice/practice_session.dart';
import 'package:itcertexam/providers/content_provider.dart';
import 'package:itcertexam/providers/home_provider.dart';
import 'package:itcertexam/providers/practice_provider.dart';
import 'package:itcertexam/providers/progress_provider.dart';
import 'package:itcertexam/providers/streak_provider.dart';

import '../home/fixtures.dart';
import '../preferences.dart';
import '../progress/fixtures.dart' show encoded;
import 'fixtures.dart';

final _exam = examWith([2]);

ProviderContainer _container() {
  final container = ProviderContainer(
    overrides: [
      examContentProvider.overrideWith(
        (ref) async =>
            ExamContent(exam: _exam, questions: questionsFor('c0-s0', 2)),
      ),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  const request = (target: SectionTarget('c0-s0'), seed: 1);

  setUp(useInMemoryPreferences);

  test('currentExamProvider は examContentProvider の試験', () async {
    final container = _container();
    expect(await container.read(currentExamProvider.future), same(_exam));
  });

  test('問題0問の節は null', () async {
    final container = _container();
    final empty = (target: SectionTarget('c0-s1'), seed: 1);
    container.listen(practiceProvider(empty), (_, _) {});
    expect(await container.read(practiceProvider(empty).future), isNull);
  });

  test('状態に合わない操作は無視する（連打で2回進まない）', () async {
    final container = _container();
    final provider = practiceProvider(request);
    container.listen(provider, (_, _) {});
    final notifier = container.read(provider.notifier);
    PracticeState? read() => container.read(provider).value;

    final start = await container.read(provider.future) as Asking;
    notifier.next();
    expect(read(), same(start), reason: '出題中の next は無視');

    final first = start.current.choiceOrder.first;
    notifier
      ..select(first)
      ..select(start.current.choiceOrder.last);
    final explaining = read() as Explaining;
    expect(
      explaining.current.selectedChoiceId,
      first,
      reason: '解説中の select は無視',
    );

    notifier
      ..next()
      ..next();
    expect(read(), isA<Asking>(), reason: '2回目の next は出題中なので無視');
    expect((read() as Asking).done, hasLength(1));

    final second = (read() as Asking).current;
    notifier
      ..select(second.choiceOrder.first)
      ..next();
    final finished = read();
    expect(finished, isA<Finished>());
    notifier
      ..select(second.choiceOrder.first)
      ..next();
    expect(read(), same(finished), reason: '結果での操作は無視');

    await Future<void>.delayed(Duration.zero);
    final progress = await container.read(progressProvider(_exam.id).future);
    expect(progress.sections.keys, ['c0-s0'], reason: '結果に着いたとき1回だけ記録');
  });

  group('対象ごとの出題と記録', () {
    // c0-s0 に5問、c0-s1 に3問と複数選択1問。
    final questions = [
      ...questionsFor('c0-s0', 5),
      ...questionsFor('c0-s1', 3),
      ...questionsFor('m', 1, type: QuestionType.multiple).map(
        (q) => Question(
          id: 'multi',
          sectionId: 'c0-s1',
          type: q.type,
          question: q.question,
          choices: q.choices,
          answerIds: q.answerIds,
          explanation: q.explanation,
          references: q.references,
        ),
      ),
    ];
    const today = Day(2026, 12, 8);
    final saved = ExamProgress(
      sections: const {
        // c0-s1 が復習時期。
        'c0-s1': SectionRecord(mastery: 1, reviewFrom: Day(2026, 12, 1)),
        'c0-s0': SectionRecord(mastery: 2, reviewFrom: today),
      },
      wrongStreaks: const {'c0-s0#1': 1, 'c0-s0#2': 0, 'multi': 0},
      bookmarkedQuestionIds: const {
        'c0-s0#1',
        'c0-s0#3',
        'c0-s1#1',
        'gone',
        'multi',
      },
    );

    ProviderContainer container({DateTime? now}) {
      useInMemoryPreferences(
        saved: {_exam.id: encoded(saved)},
        streak: const StreakRecord(count: 2, lastDay: today),
      );
      final container = ProviderContainer(
        overrides: [
          examContentProvider.overrideWith(
            (ref) async => ExamContent(exam: _exam, questions: questions),
          ),
          clockProvider.overrideWithValue(
            () => now ?? DateTime(2026, 12, 8, 12),
          ),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    Future<Asking?> start(
      ProviderContainer c,
      PracticeTarget target, {
      int seed = 3,
    }) async {
      final provider = practiceProvider((target: target, seed: seed));
      c.listen(provider, (_, _) {});
      return await c.read(provider.future) as Asking?;
    }

    List<String> ids(Asking? state) => [
      for (final item in state!.items) item.question.id,
    ];

    test('節の演習は、その節の単一選択問題だけを出す', () async {
      final c = container();
      expect(
        ids(await start(c, const SectionTarget('c0-s1'))),
        unorderedEquals(['c0-s1#1', 'c0-s1#2', 'c0-s1#3']),
      );
    });

    test('間違えた問題の演習は、一覧の単一選択問題だけを出す', () async {
      final c = container();
      expect(
        ids(await start(c, const WrongTarget())),
        unorderedEquals(['c0-s0#1', 'c0-s0#2']),
      );
    });

    test('復習時期の節の演習は、その節の問題だけを出す', () async {
      final c = container();
      expect(
        ids(await start(c, const DueTarget())),
        unorderedEquals(['c0-s1#1', 'c0-s1#2', 'c0-s1#3']),
      );
    });

    test('ブックマークの演習は、試験に無いIDと複数選択を除いて出す', () async {
      final c = container();
      expect(
        ids(await start(c, const BookmarkTarget())),
        unorderedEquals(['c0-s0#1', 'c0-s0#3', 'c0-s1#1']),
      );
    });

    test('1問のブックマーク演習は、その1問だけを出す', () async {
      final c = container();
      expect(ids(await start(c, const BookmarkTarget('c0-s1#1'))), ['c0-s1#1']);
    });

    test('ブックマークが無い問題の1問演習は null', () async {
      final c = container();
      expect(await start(c, const BookmarkTarget('c0-s0#4')), isNull);
    });

    test('対象は値として等しい', () {
      expect(const SectionTarget('a'), const SectionTarget('a'));
      expect(const SectionTarget('a'), isNot(const SectionTarget('b')));
      expect(const WrongTarget(), const WrongTarget());
      expect(const DueTarget(), isNot(const WrongTarget()));
      expect(const BookmarkTarget(), const BookmarkTarget());
      expect(const BookmarkTarget('q'), const BookmarkTarget('q'));
      expect(const BookmarkTarget('q'), isNot(const BookmarkTarget()));
      expect(
        (target: const SectionTarget('a'), seed: 1),
        (target: const SectionTarget('a'), seed: 1),
      );
    });

    /// 出た問題をすべて解いて結果まで進める。[wrongIds] の問題だけ間違える。
    Future<void> solveAll(
      ProviderContainer c,
      PracticeTarget target, {
      Set<String> wrongIds = const {},
      int seed = 3,
    }) async {
      final provider = practiceProvider((target: target, seed: seed));
      c.listen(provider, (_, _) {});
      await c.read(provider.future);
      final notifier = c.read(provider.notifier);
      for (
        var state = c.read(provider).value;
        state is Asking;
        state = c.read(provider).value
      ) {
        final item = state.current;
        notifier
          ..select(
            item.choiceOrder.firstWhere(
              (id) => item.isAnswer(id) != wrongIds.contains(item.question.id),
            ),
          )
          ..next();
      }
      await Future<void>.delayed(Duration.zero);
    }

    test('復習の演習は習熟度を変えず、復習時期の節の演習だけが基準日を動かす', () async {
      for (final (target, reviewFrom) in [
        (const WrongTarget(), const Day(2026, 12, 1)),
        (const BookmarkTarget(), const Day(2026, 12, 1)),
        (const DueTarget(), today),
      ]) {
        final c = container();
        await solveAll(c, target);
        final progress = await c.read(progressProvider(_exam.id).future);
        expect(progress.sections['c0-s0']!.mastery, 2, reason: '$target');
        expect(progress.sections['c0-s1']!.mastery, 1, reason: '$target');
        expect(
          progress.sections['c0-s1']!.reviewFrom,
          reviewFrom,
          reason: '$target',
        );
      }
    });

    test('どの演習でも、最後まで解いた日はストリークが続く', () async {
      for (final target in [
        const SectionTarget('c0-s0'),
        const WrongTarget(),
        const DueTarget(),
        const BookmarkTarget('c0-s0#1'),
      ]) {
        final c = container(now: DateTime(2026, 12, 9, 12));
        await solveAll(c, target);
        final streak = await c.read(streakProvider.future);
        expect(streak.count, 3, reason: '$target');
        expect(streak.lastDay, const Day(2026, 12, 9));
      }
    });

    test('復習時期の節に合格すると次の演習に出なくなり、不合格なら残る', () async {
      final failed = container();
      await solveAll(failed, const DueTarget(), wrongIds: {'c0-s1#1'});
      expect(await start(failed, const DueTarget(), seed: 4), isNotNull);

      final passed = container();
      await solveAll(passed, const DueTarget());
      expect(await start(passed, const DueTarget(), seed: 4), isNull);
    });

    test('間違えた問題の演習で、連続正解の回数が進み、2回で外れる', () async {
      final c = container();
      await solveAll(c, const WrongTarget(), wrongIds: {'c0-s0#2'});
      var progress = await c.read(progressProvider(_exam.id).future);
      // #1 は1→2で外れ、#2 は間違えて0のまま。複数選択は出ないので残る。
      expect(progress.wrongStreaks, {'c0-s0#2': 0, 'multi': 0});
      await solveAll(c, const WrongTarget(), seed: 4);
      progress = await c.read(progressProvider(_exam.id).future);
      expect(progress.wrongStreaks, {'c0-s0#2': 1, 'multi': 0});
    });

    test('1問のブックマーク演習は、その問題の結果だけを記録する', () async {
      final c = container();
      await solveAll(c, const BookmarkTarget('c0-s0#1'));
      final progress = await c.read(progressProvider(_exam.id).future);
      expect(progress.wrongStreaks.containsKey('c0-s0#1'), isFalse);
      expect(progress.wrongStreaks['c0-s0#2'], 0);
    });

    test('節の演習は習熟度を更新する', () async {
      final c = container();
      await solveAll(c, const SectionTarget('c0-s1'));
      final progress = await c.read(progressProvider(_exam.id).future);
      expect(progress.sections['c0-s1']!.mastery, 2);
    });
  });
}
