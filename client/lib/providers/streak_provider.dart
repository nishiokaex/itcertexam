import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../progress/day.dart';
import '../progress/exam_progress.dart';
import '../progress/progress_rules.dart';
import '../progress/streak_store.dart';
import 'progress_provider.dart';

/// 全試験で1つのストリーク。学習履歴を削除しても残る。
class StreakNotifier extends AsyncNotifier<StreakRecord> {
  StreakStore get _store => StreakStore(ref.read(sharedPreferencesProvider));

  @override
  Future<StreakRecord> build() => _store.load();

  /// 今日、演習を終えたことを記録する。
  /// メモリ上の状態を先に更新し、そのあと保存する。保存に失敗しても進める。
  Future<void> recordToday() async {
    final today = Day.fromDateTime(ref.read(clockProvider)());
    await future;
    final next = ProgressRules.streakAfter(state.requireValue, today);
    state = AsyncData(next);
    try {
      await _store.save(next);
    } catch (e) {
      debugPrint('ストリークを保存できなかった: $e');
    }
  }
}

final streakProvider = AsyncNotifierProvider<StreakNotifier, StreakRecord>(
  StreakNotifier.new,
);
