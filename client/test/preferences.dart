import 'package:itcertexam/progress/progress_store.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// 端末の保存先を、アプリを再起動しても残るメモリ上のものにする。
/// [saved] は試験IDごとの保存済みの文字列。
void useInMemoryPreferences({Map<String, String> saved = const {}}) {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData({
        for (final MapEntry(:key, :value) in saved.entries)
          ProgressStore.keyFor(key): value,
      });
}
