import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itcertexam/data/exam_content.dart';
import 'package:itcertexam/practice/practice_session.dart';
import 'package:itcertexam/progress/answer_history.dart';
import 'package:itcertexam/progress/day.dart';
import 'package:itcertexam/progress/exam_progress.dart';
import 'package:itcertexam/progress/history_store.dart';
import 'package:itcertexam/providers/history_provider.dart';
import 'package:itcertexam/providers/practice_provider.dart';
import 'package:itcertexam/providers/progress_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../home/fixtures.dart';
import '../practice/fixtures.dart';
import '../preferences.dart';
import 'fixtures.dart';

final _content = ExamContent(
  exam: examWith([2]),
  questions: [...questionsFor('c0-s0', 3), ...questionsFor('c0-s1', 2)],
);
final _now = DateTime(2026, 12, 8, 12);

/// c0-s1 が復習時期で、間違えた問題とブックマークが1問ずつある。
final _saved = encoded(
  const ExamProgress(
    sections: {
      'c0-s1': SectionRecord(mastery: 1, reviewFrom: Day(2026, 12, 1)),
    },
    wrongStreaks: {'c0-s0#1': 0},
    bookmarkedQuestionIds: {'c0-s0#2'},
  ),
);

ProviderContainer _launch([ExamContent? content]) =>
    appContainer(content ?? _content, clock: () => _now);

/// [target] の演習を、先頭の1問だけ間違えて解く。[stopAfter] 問で止められる。
Future<void> _solve(
  ProviderContainer container,
  PracticeTarget target, {
  int? stopAfter,
}) async {
  final provider = practiceProvider((target: target, seed: 1));
  final subscription = container.listen(provider, (_, _) {});
  await container.read(provider.future);
  final notifier = container.read(provider.notifier);
  for (
    var state = container.read(provider).value;
    state is Asking && state.done.length != stopAfter;
    state = container.read(provider).value
  ) {
    final item = state.current;
    final correct = state.done.isNotEmpty;
    notifier
      ..select(
        item.choiceOrder.firstWhere((id) => item.isAnswer(id) == correct),
      )
      ..next();
  }
  await Future<void>.delayed(Duration.zero);
  subscription.close();
}

Future<List<PracticeRecord>> _records(
  ProviderContainer container, {
  String? examId,
}) async => (await container.read(
  answerHistoryProvider(examId ?? _content.exam.id).future,
)).records;

/// [failing] の間、保存だけ失敗する保存先。
base class _FailingSave extends InMemorySharedPreferencesAsync {
  _FailingSave() : super.empty();

  bool failing = true;

  @override
  Future<bool> setString(
    String key,
    String value,
    SharedPreferencesOptions options,
  ) {
    if (failing) throw Exception('disk full');
    return super.setString(key, value, options);
  }
}

void main() {
  setUp(() => useInMemoryPreferences(saved: {_content.exam.id: _saved}));

  test('4種類の演習を最後まで解くと1件ずつ記録され、再起動後も残る', () async {
    final first = _launch();
    for (final target in [
      const WrongTarget(),
      const DueTarget(),
      const BookmarkTarget(),
      const SectionTarget('c0-s0'),
    ]) {
      await _solve(first, target);
    }

    final records = await _records(_launch());
    expect(
      [for (final r in records) (r.kind, r.answers.length)],
      [
        (PracticeKind.wrong, 1),
        (PracticeKind.due, 2),
        (PracticeKind.bookmark, 1),
        (PracticeKind.section, 3),
      ],
    );
    expect(records.last.finishedAt, _now.toUtc());
    expect(
      [for (final a in records.last.answers) a.isCorrect],
      [false, true, true],
    );
    expect(
      {for (final a in records.last.answers) a.questionId},
      {'c0-s0#1', 'c0-s0#2', 'c0-s0#3'},
    );
  });

  test('途中で閉じると記録しない', () async {
    final container = _launch();
    await _solve(container, const SectionTarget('c0-s0'), stopAfter: 2);
    expect(await _records(container), isEmpty);
    expect(await _records(_launch()), isEmpty);
  });

  test('続けて始めた記録が互いを上書きしない', () async {
    final container = _launch();
    final notifier = container.read(
      answerHistoryProvider(_content.exam.id).notifier,
    );
    PracticeRecord record(PracticeTarget target) => PracticeRecord.of(
      target: target,
      answers: scoreOf(1, 1),
      finishedAt: _now,
    );
    await Future.wait([
      notifier.add(record(const WrongTarget())),
      notifier.add(record(const DueTarget())),
    ]);
    expect(
      [for (final r in await _records(_launch())) r.kind],
      [PracticeKind.wrong, PracticeKind.due],
    );
  });

  test('試験IDごとに分かれる', () async {
    await _solve(_launch(), const SectionTarget('c0-s0'));
    final other = ExamContent(
      exam: examWith([1], id: 'other'),
      questions: const [],
    );
    expect(await _records(_launch(other), examId: 'other'), isEmpty);
  });

  test('学習履歴を削除すると、解答の記録も消え、再起動後も空', () async {
    final container = _launch();
    await _solve(container, const SectionTarget('c0-s0'));
    expect(await _records(container), hasLength(1));

    await container.read(progressProvider(_content.exam.id).notifier).clear();
    expect(await _records(container), isEmpty);
    expect(await _records(_launch()), isEmpty);
    expect(
      await SharedPreferencesAsync().getString(
        HistoryStore.keyFor(_content.exam.id),
      ),
      isNull,
    );
  });

  test('保存に失敗しても記録は残り、次の保存で書き直される', () async {
    final disk = _FailingSave();
    SharedPreferencesAsyncPlatform.instance = disk;
    final container = _launch();
    await _solve(container, const SectionTarget('c0-s0'));
    expect(await _records(container), hasLength(1));

    disk.failing = false;
    await _solve(container, const SectionTarget('c0-s1'));
    expect(await _records(_launch()), hasLength(2));
  });

  test('壊れた保存データでも演習を記録でき、習熟度などは失わない', () async {
    await SharedPreferencesAsync().setString(
      HistoryStore.keyFor(_content.exam.id),
      '{"version": 1, ',
    );
    final container = _launch();
    await _solve(container, const WrongTarget());
    expect(await _records(_launch()), hasLength(1));
    final progress = await _launch().read(
      progressProvider(_content.exam.id).future,
    );
    expect(progress.sections['c0-s1']!.mastery, 1);
  });
}
