import 'package:itcertexam/progress/exam_progress.dart';
import 'package:itcertexam/progress/progress_store.dart';
import 'package:itcertexam/progress/streak_codec.dart';
import 'package:itcertexam/progress/streak_store.dart';
import 'package:itcertexam/settings/settings_store.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// 端末の保存先を、アプリを再起動しても残るメモリ上のものにする。
/// [saved] は試験IDごとの保存済みの学習データの文字列、[settings] は設定の文字列、
/// [streak] は保存済みのストリーク。
void useInMemoryPreferences({
  Map<String, String> saved = const {},
  String? settings,
  StreakRecord? streak,
}) {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData({
        for (final MapEntry(:key, :value) in saved.entries)
          ProgressStore.keyFor(key): value,
        SettingsStore.key: ?settings,
        if (streak != null) StreakStore.key: StreakCodec.encode(streak),
      });
}
