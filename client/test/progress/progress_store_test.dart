import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itcertexam/progress/day.dart';
import 'package:itcertexam/progress/exam_progress.dart';
import 'package:itcertexam/progress/progress_store.dart';
import 'package:itcertexam/providers/progress_provider.dart';

import '../preferences.dart';
import 'fixtures.dart';

const _a = ExamProgress(
  sections: {'s1': SectionRecord(mastery: 3, reviewFrom: Day(2026, 12, 8))},
  wrongStreaks: {'q1': 0},
  bookmarkedQuestionIds: {'q2'},
  streak: StreakRecord(count: 2, lastDay: Day(2026, 12, 8)),
);
const _b = ExamProgress(sections: {'s1': SectionRecord(mastery: 1)});

/// アプリを起動し直すたびに、新しい ProviderContainer で同じ保存先を開く。
ProgressStore _launch() {
  final container = ProviderContainer();
  addTearDown(container.dispose);
  return ProgressStore(container.read(sharedPreferencesProvider));
}

void main() {
  setUp(useInMemoryPreferences);

  test('保存して、再起動したあとに復元できる', () async {
    await _launch().save('exam-a', _a);
    final restored = await _launch().load('exam-a');
    expect(encoded(restored), encoded(_a));
  });

  test('保存が無ければ未学習', () async {
    final progress = await _launch().load('never-saved');
    expect(progress.sections, isEmpty);
    expect(progress.streak.count, 0);
  });

  test('試験IDごとに分かれる', () async {
    await _launch().save('exam-a', _a);
    await _launch().save('exam-b', _b);
    expect(encoded(await _launch().load('exam-a')), encoded(_a));
    expect(encoded(await _launch().load('exam-b')), encoded(_b));
    expect(ProgressStore.keyFor('exam-a'), 'itcertexam.progress.exam-a');
  });

  test('保存し直すと上書きされる', () async {
    await _launch().save('exam-a', _a);
    await _launch().save('exam-a', _b);
    expect(encoded(await _launch().load('exam-a')), encoded(_b));
  });

  test('削除すると再起動後も未学習で、ほかの試験は残る', () async {
    await _launch().save('exam-a', _a);
    await _launch().save('exam-b', _b);
    await _launch().remove('exam-a');
    expect((await _launch().load('exam-a')).sections, isEmpty);
    expect(encoded(await _launch().load('exam-b')), encoded(_b));
  });

  test('保存が無いものを削除しても投げない', () async {
    await _launch().remove('never-saved');
    expect((await _launch().load('never-saved')).sections, isEmpty);
  });

  test('壊れたデータでも読めて、次の保存で直る', () async {
    useInMemoryPreferences(saved: {'exam-a': '{"version": 1, broken'});
    expect((await _launch().load('exam-a')).sections, isEmpty);
    await _launch().save('exam-a', _a);
    expect(encoded(await _launch().load('exam-a')), encoded(_a));
  });

  test('版が違うデータも未学習として読む', () async {
    useInMemoryPreferences(
      saved: {'exam-a': '{"version": 99, "sections": {}}'},
    );
    expect((await _launch().load('exam-a')).sections, isEmpty);
  });

  test('文字列でない値が入っていても未学習として読む', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final preferences = container.read(sharedPreferencesProvider);
    await preferences.setInt(ProgressStore.keyFor('exam-a'), 3);
    expect((await ProgressStore(preferences).load('exam-a')).sections, isEmpty);
  });
}
