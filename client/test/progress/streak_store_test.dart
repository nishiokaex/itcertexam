import 'package:flutter_test/flutter_test.dart';
import 'package:itcertexam/progress/day.dart';
import 'package:itcertexam/progress/exam_progress.dart';
import 'package:itcertexam/progress/progress_store.dart';
import 'package:itcertexam/progress/streak_codec.dart';
import 'package:itcertexam/progress/streak_store.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../preferences.dart';
import 'fixtures.dart';

Future<(int, Day?)> _load() async {
  final streak = await StreakStore(SharedPreferencesAsync()).load();
  return (streak.count, streak.lastDay);
}

String _v2(int count, String lastDay) =>
    '{"version":2,"sections":{},"wrongStreaks":{},"bookmarkedQuestionIds":[],'
    '"streak":{"count":$count,"lastDay":"$lastDay"}}';

const _v1 =
    '{"version":1,"sections":{},"wrongQuestionIds":[],'
    '"streak":{"count":4,"lastDay":"2026-12-05"}}';

base class _ReadOnly extends InMemorySharedPreferencesAsync {
  _ReadOnly(super.data) : super.withData();

  @override
  Future<bool> setString(
    String key,
    String value,
    SharedPreferencesOptions options,
  ) => throw Exception('disk full');
}

void main() {
  setUp(useInMemoryPreferences);

  test('保存して読み直せる', () async {
    await StreakStore(SharedPreferencesAsync())
        .save(const StreakRecord(count: 3, lastDay: Day(2026, 12, 8)));
    expect(await _load(), (3, const Day(2026, 12, 8)));
    expect(
      await SharedPreferencesAsync().getString('itcertexam.streak'),
      '{"version":1,"count":3,"lastDay":"2026-12-08"}',
    );
  });

  test('何も無ければ0', () async => expect(await _load(), (0, null)));

  group('試験ごとの学習データからの引き継ぎ', () {
    test('版1と版2から引き継ぐ', () async {
      useInMemoryPreferences(saved: {'a': _v1});
      expect(await _load(), (4, const Day(2026, 12, 5)));
      useInMemoryPreferences(saved: {'a': _v2(3, '2026-12-08')});
      expect(await _load(), (3, const Day(2026, 12, 8)));
    });

    test('最後の日が新しいほう、同じ日なら多いほうを採る', () async {
      final older = _v2(9, '2026-12-01');
      final newer = _v2(2, '2026-12-08');
      final newerLonger = _v2(5, '2026-12-08');
      for (final order in [
        [older, newer, newerLonger],
        [newerLonger, newer, older],
      ]) {
        useInMemoryPreferences(
          saved: {for (final (i, s) in order.indexed) 'exam-$i': s},
        );
        expect(await _load(), (5, const Day(2026, 12, 8)));
      }
    });

    test('壊れた学習データと版3は飛ばす', () async {
      useInMemoryPreferences(
        saved: {
          'a': '{broken',
          'b': encoded(ExamProgress.empty),
          'c': _v2(3, '2026-12-08'),
        },
      );
      expect(await _load(), (3, const Day(2026, 12, 8)));
    });

    test('引き継ぐのは1回だけ', () async {
      useInMemoryPreferences(saved: {'a': _v2(3, '2026-12-08')});
      await _load();
      await SharedPreferencesAsync().setString(
        ProgressStore.keyFor('a'),
        _v2(99, '2026-12-31'),
      );
      expect(await _load(), (3, const Day(2026, 12, 8)));
    });

    test('保存に失敗しても、引き継いだ値を返す', () async {
      SharedPreferencesAsyncPlatform.instance = _ReadOnly({
        ProgressStore.keyFor('a'): _v2(3, '2026-12-08'),
      });
      expect(await _load(), (3, const Day(2026, 12, 8)));
    });
  });

  test('壊れたストリークは0で、引き継ぎをやり直さない', () async {
    for (final broken in [
      '',
      '[]',
      '{"version":2,"count":1}',
      '{"version":1}',
      '{"version":1,"count":-1}',
      '{"version":1,"count":1,"lastDay":"2026-02-30"}',
    ]) {
      useInMemoryPreferences(saved: {'a': _v2(3, '2026-12-08')});
      await SharedPreferencesAsync().setString(StreakStore.key, broken);
      expect(await _load(), (0, null), reason: broken);
    }
  });

  test('空のストリークも往復できる', () {
    final restored = StreakCodec.decode(
      StreakCodec.encode(const StreakRecord()),
    );
    expect((restored.count, restored.lastDay), (0, null));
  });
}
