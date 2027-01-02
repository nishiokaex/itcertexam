import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itcertexam/data/exam_content.dart';
import 'package:itcertexam/practice/practice_session.dart';
import 'package:itcertexam/progress/day.dart';
import 'package:itcertexam/providers/practice_provider.dart';
import 'package:itcertexam/providers/progress_provider.dart';
import 'package:itcertexam/providers/content_provider.dart';
import 'package:itcertexam/providers/settings_provider.dart';
import 'package:itcertexam/providers/streak_provider.dart';
import 'package:itcertexam/settings/app_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/types.dart';

import '../home/fixtures.dart';
import '../practice/fixtures.dart';
import '../preferences.dart';
import 'fixtures.dart';

final _content = ExamContent(
  exam: examWith([2, 2]),
  questions: [...questionsFor('c0-s0', 10), ...questionsFor('c0-s1', 10)],
);

int _seed = 0;
PracticeRequest _request(String sectionId) =>
    (target: SectionTarget(sectionId), seed: _seed++);

/// 先頭の [wrong] 問を間違えながら結果まで進める。[stopAfter] 問解いたら、
/// 次の問題を出したまま止める（途中で閉じた状態）。
Future<void> _solve(
  ProviderContainer container,
  String sectionId, {
  int wrong = 0,
  int stopAfter = 10,
}) async {
  final provider = practiceProvider(_request(sectionId));
  container.listen(provider, (_, _) {});
  await container.read(provider.future);
  final notifier = container.read(provider.notifier);
  var answered = 0;
  while (true) {
    switch (container.read(provider).value) {
      case Asking(:final current):
        if (answered == stopAfter) return;
        final correctChoice = current.question.answerIds.first;
        final wrongChoice = current.choiceOrder.firstWhere(
          (id) => id != correctChoice,
        );
        notifier.select(answered++ < wrong ? wrongChoice : correctChoice);
      case Explaining():
        notifier.next();
      case Finished():
        // 記録は非同期なので、保存まで進ませる。
        await Future<void>.delayed(Duration.zero);
        return;
      case null:
        return;
    }
  }
}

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
  setUp(useInMemoryPreferences);

  test('演習を最後まで解くと記録され、再起動後も残る', () async {
    final first = appContainer(_content, clock: () => DateTime(2026, 12, 8, 9));
    await _solve(first, 'c0-s0');

    final record = (await first.read(
      progressProvider(_content.exam.id).future,
    ));
    expect(record.sections['c0-s0']!.mastery, 1);
    expect(record.sections['c0-s0']!.reviewFrom, const Day(2026, 12, 8));
    expect((await first.read(streakProvider.future)).count, 1);

    final restarted = appContainer(
      _content,
      clock: () => DateTime(2026, 12, 8, 20),
    );
    final restored = await restarted.read(
      progressProvider(_content.exam.id).future,
    );
    expect(restored.sections['c0-s0']!.mastery, 1);
    expect((await restarted.read(streakProvider.future)).count, 1);
    final snapshot = await restarted.read(progressSnapshotProvider.future);
    expect(snapshot.sections['c0-s0']!.mastery, 1);
    expect(snapshot.streak, 1);
  });

  test('正答率が基準未満なら習熟度は上がらず、間違えた問題と復習の問題数に出る', () async {
    final container = appContainer(
      _content,
      clock: () => DateTime(2026, 12, 8),
    );
    await _solve(container, 'c0-s0', wrong: 3);

    final progress = await container.read(
      progressProvider(_content.exam.id).future,
    );
    expect(progress.sections['c0-s0']!.mastery, 0);
    expect(progress.wrongQuestionIds, hasLength(3));
    expect((await container.read(streakProvider.future)).count, 1);

    final snapshot = await container.read(progressSnapshotProvider.future);
    expect(snapshot.reviewQuestionCount, 3);
  });

  test('アプリを開いたまま日付をまたぐと、再取得で今日のストリークになる', () async {
    var now = DateTime(2026, 12, 8, 23);
    final container = appContainer(_content, clock: () => now);
    await _solve(container, 'c0-s0');
    container.listen(progressSnapshotProvider, (_, _) {});
    expect((await container.read(progressSnapshotProvider.future)).streak, 1);

    now = DateTime(2026, 12, 12, 9);
    container.invalidate(progressSnapshotProvider);
    final snapshot = await container.read(progressSnapshotProvider.future);
    expect(snapshot.streak, 0);
    expect(snapshot.sections['c0-s0']!.reviewDue, isTrue);
  });

  test('途中で閉じると何も記録しない', () async {
    final first = appContainer(_content);
    await _solve(first, 'c0-s0', stopAfter: 9);
    await Future<void>.delayed(Duration.zero);

    final progress = await first.read(
      progressProvider(_content.exam.id).future,
    );
    expect(progress.sections, isEmpty);
    expect((await first.read(streakProvider.future)).count, 0);

    final restarted = appContainer(_content);
    expect(
      (await restarted.read(progressProvider(_content.exam.id).future))
          .sections,
      isEmpty,
    );
  });

  test('日付をまたぐとストリークが動き、2日空くと表示が0になる', () async {
    var now = DateTime(2026, 12, 8, 23, 59);
    final container = appContainer(_content, clock: () => now);

    await _solve(container, 'c0-s0');
    now = DateTime(2026, 12, 9, 0, 1);
    await _solve(container, 'c0-s1');
    expect((await container.read(streakProvider.future)).count, 2);

    now = DateTime(2026, 12, 10, 12);
    container.invalidate(progressSnapshotProvider);
    expect((await container.read(progressSnapshotProvider.future)).streak, 2);

    now = DateTime(2026, 12, 11, 12);
    container.invalidate(progressSnapshotProvider);
    expect((await container.read(progressSnapshotProvider.future)).streak, 0);

    await _solve(container, 'c0-s1');
    expect((await container.read(streakProvider.future)).count, 1);
  });

  test('記録すると、ホームの入力が更新される', () async {
    final container = appContainer(
      _content,
      clock: () => DateTime(2026, 12, 8),
    );
    container.listen(progressSnapshotProvider, (_, _) {});
    expect(
      (await container.read(progressSnapshotProvider.future)).sections,
      isEmpty,
    );
    await _solve(container, 'c0-s0');
    await Future<void>.delayed(Duration.zero);
    expect(
      (await container.read(progressSnapshotProvider.future))
          .sections['c0-s0']!
          .mastery,
      1,
    );
  });

  test('保存に失敗しても画面の状態は進み、次の保存で書き直される', () async {
    final disk = _FailingSave();
    SharedPreferencesAsyncPlatform.instance = disk;
    final container = appContainer(
      _content,
      clock: () => DateTime(2026, 12, 8),
    );
    await _solve(container, 'c0-s0');
    expect(
      (await container.read(progressProvider(_content.exam.id).future))
          .sections['c0-s0']!
          .mastery,
      1,
    );

    disk.failing = false;
    await _solve(container, 'c0-s1');
    final restarted = appContainer(_content);
    final restored = await restarted.read(
      progressProvider(_content.exam.id).future,
    );
    expect(restored.sections.keys, {'c0-s0', 'c0-s1'});
  });

  test('試験の保存データは試験IDごとのキーに入る', () async {
    final container = appContainer(_content);
    await _solve(container, 'c0-s0');
    final raw = await SharedPreferencesAsync().getString(
      'itcertexam.progress.test',
    );
    expect(raw, contains('"c0-s0"'));
  });

  test('別の試験は別の保存データ', () async {
    final first = appContainer(_content);
    await _solve(first, 'c0-s0');
    final other = ProviderContainer(
      overrides: [
        examContentProvider.overrideWith(
          (ref) async => ExamContent(
            exam: examWith([1], id: 'other'),
            questions: const [],
          ),
        ),
      ],
    );
    addTearDown(other.dispose);
    expect(
      (await other.read(progressProvider('other').future)).sections,
      isEmpty,
    );
  });

  group('ブックマーク', () {
    Future<void> toggle(ProviderContainer c, String id) async {
      await c
          .read(progressProvider(_content.exam.id).notifier)
          .toggleBookmark(id);
    }

    test('付け外しでき、再起動後も残る', () async {
      final container = appContainer(_content);
      await toggle(container, 'c0-s0#1');
      await toggle(container, 'c0-s0#2');
      await toggle(container, 'c0-s0#1');
      expect(
        (await container.read(progressProvider(_content.exam.id).future))
            .bookmarkedQuestionIds,
        {'c0-s0#2'},
      );

      final restarted = appContainer(_content);
      expect(
        (await restarted.read(progressProvider(_content.exam.id).future))
            .bookmarkedQuestionIds,
        {'c0-s0#2'},
      );
    });

    test('同じ回に始めた付け外しが互いを上書きしない', () async {
      final container = appContainer(_content);
      final notifier = container.read(
        progressProvider(_content.exam.id).notifier,
      );
      await Future.wait([
        notifier.toggleBookmark('c0-s0#1'),
        notifier.toggleBookmark('c0-s0#2'),
      ]);
      expect(
        (await container.read(progressProvider(_content.exam.id).future))
            .bookmarkedQuestionIds,
        {'c0-s0#1', 'c0-s0#2'},
      );
      final restarted = appContainer(_content);
      expect(
        (await restarted.read(progressProvider(_content.exam.id).future))
            .bookmarkedQuestionIds,
        {'c0-s0#1', 'c0-s0#2'},
      );
    });

    test('試験IDごとに分かれる', () async {
      await toggle(appContainer(_content), 'c0-s0#1');
      final other = ProviderContainer(
        overrides: [
          examContentProvider.overrideWith(
            (ref) async => ExamContent(
              exam: examWith([1], id: 'other'),
              questions: const [],
            ),
          ),
        ],
      );
      addTearDown(other.dispose);
      expect(
        (await other.read(progressProvider('other').future))
            .bookmarkedQuestionIds,
        isEmpty,
      );
    });

    test('演習を記録してもブックマークは変わらない', () async {
      final container = appContainer(_content);
      await toggle(container, 'c0-s1#1');
      await _solve(container, 'c0-s0', wrong: 2);
      expect(
        (await container.read(progressProvider(_content.exam.id).future))
            .bookmarkedQuestionIds,
        {'c0-s1#1'},
      );
    });

    test('保存に失敗しても状態は更新され、次の保存で書き直される', () async {
      final disk = _FailingSave();
      SharedPreferencesAsyncPlatform.instance = disk;
      final container = appContainer(_content);
      await toggle(container, 'c0-s0#1');
      expect(
        (await container.read(progressProvider(_content.exam.id).future))
            .bookmarkedQuestionIds,
        {'c0-s0#1'},
      );

      disk.failing = false;
      await toggle(container, 'c0-s0#2');
      final restored = await appContainer(_content)
          .read(progressProvider(_content.exam.id).future);
      expect(restored.bookmarkedQuestionIds, {'c0-s0#1', 'c0-s0#2'});
    });

    test('学習履歴の削除でブックマークも消える', () async {
      final container = appContainer(_content);
      await toggle(container, 'c0-s0#1');
      await container.read(progressProvider(_content.exam.id).notifier).clear();
      expect(
        (await container.read(progressProvider(_content.exam.id).future))
            .bookmarkedQuestionIds,
        isEmpty,
      );
      final restarted = appContainer(_content);
      expect(
        (await restarted.read(progressProvider(_content.exam.id).future))
            .bookmarkedQuestionIds,
        isEmpty,
      );
    });
  });

  group('学習履歴の削除', () {
    test('未学習に戻り、保存も消え、再起動後も戻らない。ストリーク、試験日、言語は残る', () async {
      final container = appContainer(
        _content,
        clock: () => DateTime(2026, 12, 8),
      );
      container.listen(progressSnapshotProvider, (_, _) {});
      await container.read(settingsProvider.future);
      await container
          .read(settingsProvider.notifier)
          .setExamDate('test', const Day(2026, 12, 26));
      await container
          .read(settingsProvider.notifier)
          .setLanguage(AppLanguage.en);
      await _solve(container, 'c0-s0');
      await _solve(container, 'c0-s1', wrong: 3);
      var snapshot = await container.read(progressSnapshotProvider.future);
      expect((snapshot.streak, snapshot.sections['c0-s0']!.mastery), (1, 1));
      expect(snapshot.reviewQuestionCount, 3);

      await container.read(progressProvider(_content.exam.id).notifier).clear();
      await Future<void>.delayed(Duration.zero);

      final progress = await container.read(
        progressProvider(_content.exam.id).future,
      );
      expect(progress.sections, isEmpty);
      expect(progress.wrongQuestionIds, isEmpty);
      expect((await container.read(streakProvider.future)).count, 1);
      snapshot = await container.read(progressSnapshotProvider.future);
      expect(snapshot.streak, 1, reason: 'ストリークは消さない');
      expect(snapshot.sections, isEmpty);
      expect(snapshot.reviewQuestionCount, 0);
      expect(snapshot.daysToExam, 18);
      expect(
        await SharedPreferencesAsync().getString('itcertexam.progress.test'),
        isNull,
      );

      final restarted = appContainer(_content);
      expect(
        (await restarted.read(progressProvider(_content.exam.id).future))
            .sections,
        isEmpty,
      );
      final settings = await restarted.read(settingsProvider.future);
      expect(settings.language, AppLanguage.en);
      expect(settings.examDates['test'], const Day(2026, 12, 26));
    });

    test('削除のあとも演習を記録できる', () async {
      final container = appContainer(_content);
      await _solve(container, 'c0-s0');
      await container.read(progressProvider(_content.exam.id).notifier).clear();
      await _solve(container, 'c0-s1');
      final restarted = appContainer(_content);
      final restored = await restarted.read(
        progressProvider(_content.exam.id).future,
      );
      expect(restored.sections.keys, {'c0-s1'});
    });

    test('保存の削除に失敗しても、画面の状態は未学習に戻る', () async {
      final disk = _FailingRemove();
      SharedPreferencesAsyncPlatform.instance = disk;
      final container = appContainer(_content);
      await _solve(container, 'c0-s0');
      await container.read(progressProvider(_content.exam.id).notifier).clear();
      expect(
        (await container.read(progressProvider(_content.exam.id).future))
            .sections,
        isEmpty,
      );
    });
  });
}

/// 削除だけ失敗する保存先。
base class _FailingRemove extends InMemorySharedPreferencesAsync {
  _FailingRemove() : super.empty();

  @override
  Future<bool> clear(
    ClearPreferencesParameters parameters,
    SharedPreferencesOptions options,
  ) => throw Exception('disk full');
}
