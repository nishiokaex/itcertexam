import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'exam_progress.dart';
import 'progress_codec.dart';
import 'progress_store.dart';
import 'streak_codec.dart';

/// 全試験で1つのストリークを端末に読み書きする。
class StreakStore {
  const StreakStore(this._preferences);

  final SharedPreferencesAsync _preferences;

  static const key = 'itcertexam.streak';

  /// 保存が無ければ、試験ごとの学習データ（版1、版2）から引き継いで保存する。
  /// 読めなければ0として返す。投げない。
  Future<StreakRecord> load() async {
    final StreakRecord inherited;
    try {
      final source = await _preferences.getString(key);
      if (source != null) return StreakCodec.decode(source);
      inherited = await _inherit();
    } catch (e) {
      debugPrint('ストリークを読めなかった: $e');
      return const StreakRecord();
    }
    try {
      await save(inherited);
    } catch (e) {
      debugPrint('引き継いだストリークを保存できなかった: $e');
    }
    return inherited;
  }

  Future<void> save(StreakRecord streak) =>
      _preferences.setString(key, StreakCodec.encode(streak));

  /// 最後の日が最も新しいもの。同じ日なら日数の多いほう。
  Future<StreakRecord> _inherit() async {
    var best = const StreakRecord();
    for (final key in await ProgressStore(_preferences).savedKeys()) {
      final streak = ProgressCodec.decodeLegacyStreak(
        await _preferences.getString(key),
      );
      if (streak != null && _isNewer(streak, best)) best = streak;
    }
    return best;
  }

  static bool _isNewer(StreakRecord a, StreakRecord b) {
    final (aDay, bDay) = (a.lastDay, b.lastDay);
    if (aDay == null) return false;
    if (bDay == null) return true;
    final order = aDay.compareTo(bDay);
    return order > 0 || order == 0 && a.count > b.count;
  }
}
