import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itcertexam/practice/practice_session.dart';
import 'package:itcertexam/progress/day.dart';
import 'package:itcertexam/progress/exam_progress.dart';
import 'package:itcertexam/providers/content_provider.dart';
import 'package:itcertexam/providers/history_provider.dart';
import 'package:itcertexam/providers/practice_provider.dart';
import 'package:itcertexam/providers/progress_provider.dart';
import 'package:itcertexam/providers/settings_provider.dart';
import 'package:itcertexam/providers/streak_provider.dart';
import 'package:itcertexam/settings/app_settings.dart';
import 'package:itcertexam/settings/settings_codec.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../preferences.dart';
import '../progress/fixtures.dart' show encoded;
import 'fixtures.dart';

/// アプリの起動。同じ保存先を使うので、続けて呼ぶと再起動になる。
ProviderContainer _launch({ExamBundle? bundle, DateTime Function()? clock}) =>
    ProviderContainer.test(
      overrides: examOverrides(bundle ?? ExamBundle(), clock: clock),
      retry: (_, _) => null,
    );

Future<String> _currentExam(ProviderContainer c) async =>
    (await c.read(examContentProvider.future)).exam.id;

Future<void> _select(ProviderContainer c, String examId) =>
    c.read(settingsProvider.notifier).selectExam(examId);

String _selected(String examId) =>
    SettingsCodec.encode(AppSettings(selectedExamId: examId));

/// 学習中の試験の節を最後まで正解する。[beforeSave] は、結果に着いた直後に呼ぶ。
Future<void> _solve(
  ProviderContainer c, {
  String sectionId = 'c0-s0',
  void Function()? beforeSave,
}) async {
  final provider = practiceProvider((
    target: SectionTarget(sectionId),
    seed: 1,
  ));
  final subscription = c.listen(provider, (_, _) {});
  await c.read(provider.future);
  c.read(provider.notifier)
    ..select('a')
    ..next();
  expect(c.read(provider).value, isA<Finished>());
  beforeSave?.call();
  subscription.close();
  await Future<void>.delayed(const Duration(milliseconds: 10));
}

Future<Set<String>> _studied(ProviderContainer c, String examId) async =>
    (await c.read(progressProvider(examId).future)).sections.keys.toSet();

void main() {
  setUp(useInMemoryPreferences);

  group('学習中の試験', () {
    test('未選択なら先頭の試験', () async {
      expect(await _currentExam(_launch()), examA);
    });

    test('選んだ試験に切り替わり、再起動後も残る', () async {
      final container = _launch();
      expect(await _currentExam(container), examA);
      await _select(container, examB);
      expect(await _currentExam(container), examB);
      expect(await _currentExam(_launch()), examB);
    });

    test('選んだ試験が一覧に無ければ先頭の試験。一覧に戻れば選んだ試験', () async {
      useInMemoryPreferences(settings: _selected(examB));
      final without = _launch(bundle: ExamBundle(examIds: [examA]));
      expect(await _currentExam(without), examA);
      expect(await _currentExam(_launch()), examB);
    });

    test('言語と試験日を変えても、試験データを読み直さない', () async {
      final container = _launch();
      var loads = 0;
      container.listen(examContentProvider, (_, next) {
        if (next.hasValue && !next.isLoading) loads++;
      });
      await _currentExam(container);
      final settings = container.read(settingsProvider.notifier);
      await settings.setLanguage(AppLanguage.en);
      await settings.setExamDate(examA, const Day(2027, 1, 31));
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(loads, 1);
    });

    test('一覧は exams.json の順で、問題は読まない', () async {
      final bundle = ExamBundle();
      final exams = await _launch(bundle: bundle).read(examListProvider.future);
      expect([for (final e in exams) e.id], [examA, examB]);
      expect(bundle.loaded, isNot(contains(endsWith('questions.json'))));
    });

    test('読み込みに失敗しても、作り直せば読める', () async {
      final bundle = ExamBundle()..failing.add('$examA/questions.json');
      final container = _launch(bundle: bundle);
      await expectLater(
        container.read(examContentProvider.future),
        throwsStateError,
      );
      bundle.failing.clear();
      container.invalidate(examContentProvider);
      expect(await _currentExam(container), examA);
    });
  });

  group('起動時の試験選択画面を出すか', () {
    Future<bool> needs({ExamBundle? bundle}) =>
        _launch(bundle: bundle).read(needsExamSelectionProvider.future);

    test('試験が2つで、未選択で、学習データが無ければ出す', () async {
      expect(await needs(), isTrue);
    });

    test('試験が1つなら出さない', () async {
      expect(await needs(bundle: ExamBundle(examIds: [examA])), isFalse);
    });

    test('学習データがあれば出さない。試験の一覧も待たない', () async {
      useInMemoryPreferences(saved: {examA: encoded(ExamProgress.empty)});
      final bundle = ExamBundle();
      expect(await needs(bundle: bundle), isFalse);
      expect(bundle.loaded, isEmpty);
    });

    test('一度でも選んでいれば、一覧に無い試験でも出さない', () async {
      useInMemoryPreferences(settings: _selected('gone'));
      expect(await needs(), isFalse);
    });

    test('言語だけを変えた人には出す', () async {
      useInMemoryPreferences(
        settings: SettingsCodec.encode(
          const AppSettings(language: AppLanguage.en),
        ),
      );
      expect(await needs(), isTrue);
    });

    test('判定に失敗したら出さない', () async {
      expect(
        await needs(bundle: ExamBundle()..failing.add('exams.json')),
        isFalse,
      );
    });

    test('試験を選ぶと、出さないに変わる', () async {
      final container = _launch();
      container.listen(needsExamSelectionProvider, (_, _) {});
      expect(await container.read(needsExamSelectionProvider.future), isTrue);
      await _select(container, examA);
      expect(await container.read(needsExamSelectionProvider.future), isFalse);
    });
  });

  group('試験ごとの学習データ', () {
    test('節IDが同じでも混ざらず、切り替えて戻っても残る', () async {
      final container = _launch();
      await _solve(container);
      await _select(container, examB);
      expect(await _studied(container, examB), isEmpty);
      await _solve(container, sectionId: 'c1-s0');

      for (final c in [container, _launch()]) {
        expect(await _studied(c, examA), {'c0-s0'});
        expect(await _studied(c, examB), {'c1-s0'});
        for (final id in [examA, examB]) {
          final history = await c.read(answerHistoryProvider(id).future);
          expect(history.records, hasLength(1), reason: id);
        }
      }
    });

    test('演習を終えた直後に切り替えても、解いた試験に記録する', () async {
      final container = _launch();
      await _solve(
        container,
        beforeSave: () => _select(container, examB).ignore(),
      );
      expect(await _currentExam(container), examB);

      final restarted = _launch();
      expect(await _studied(restarted, examA), {'c0-s0'});
      expect(await _studied(restarted, examB), isEmpty);
      final history = answerHistoryProvider(examB).future;
      expect((await restarted.read(history)).records, isEmpty);
    });

    test('削除は指定した試験だけで、ほかの試験とストリークは残る', () async {
      final container = _launch();
      await _solve(container);
      await _select(container, examB);
      await _solve(container);
      await container.read(progressProvider(examB).notifier).clear();

      final restarted = _launch();
      expect(await _studied(restarted, examA), {'c0-s0'});
      expect(await _studied(restarted, examB), isEmpty);
      expect((await restarted.read(streakProvider.future)).count, 1);
    });
  });

  group('ストリーク', () {
    test('同じ日に2つの試験を解いても1日、別の試験を翌日に解くと続く', () async {
      var now = DateTime(2026, 12, 8, 9);
      final container = _launch(clock: () => now);
      await _solve(container);
      await _select(container, examB);
      await _solve(container);
      expect((await container.read(streakProvider.future)).count, 1);

      now = DateTime(2026, 12, 9, 9);
      await _solve(container, sectionId: 'c1-s0');
      for (final id in [examB, examA]) {
        await _select(container, id);
        final snapshot = await container.read(progressSnapshotProvider.future);
        expect(snapshot.streak, 2, reason: id);
      }
      expect((await _launch().read(streakProvider.future)).count, 2);
    });

    test('版2の学習データを書き直す前に、ストリークを引き継ぐ', () async {
      const old =
          '{"version":2,"sections":{},"wrongStreaks":{},'
          '"bookmarkedQuestionIds":[],'
          '"streak":{"count":7,"lastDay":"2026-12-07"}}';
      Future<int> afterUpdate(
        Future<void> Function(ProgressNotifier) update,
      ) async {
        useInMemoryPreferences(saved: {examA: old});
        // ストリークをまだ誰も読んでいない状態で、学習データを変える。
        await update(_launch().read(progressProvider(examA).notifier));
        final raw = await SharedPreferencesAsync().getString(
          'itcertexam.progress.$examA',
        );
        expect(raw, isNot(old));
        return (await _launch().read(streakProvider.future)).count;
      }

      expect(await afterUpdate((n) => n.toggleBookmark('c0-s0#1')), 7);
      expect(await afterUpdate((n) => n.clear()), 7);
    });
  });
}
