import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../progress/day.dart';
import '../settings/app_settings.dart';
import '../settings/settings_store.dart';
import 'content_provider.dart';
import 'progress_provider.dart';

/// アプリ全体の設定。
class SettingsNotifier extends AsyncNotifier<AppSettings> {
  SettingsStore get _store =>
      SettingsStore(ref.read(sharedPreferencesProvider));

  @override
  Future<AppSettings> build() => _store.load();

  Future<void> setLanguage(AppLanguage language) =>
      _update((s) => s.withLanguage(language));

  /// 学習する試験を切り替える。
  Future<void> selectExam(String examId) =>
      _update((s) => s.withSelectedExam(examId));

  /// [day] が null なら試験日を消す。
  Future<void> setExamDate(String examId, Day? day) =>
      _update((s) => s.withExamDate(examId, day));

  var _queue = Future<void>.value();

  /// 続けて呼ばれても取りこぼさないよう、1件ずつ順に実行する。
  Future<void> _update(AppSettings Function(AppSettings) change) {
    final run = _queue.then((_) => _apply(change));
    _queue = run;
    return run;
  }

  /// メモリ上の状態を先に更新し、そのあと保存する。保存に失敗しても進める。
  Future<void> _apply(AppSettings Function(AppSettings) change) async {
    final next = change(await future);
    state = AsyncData(next);
    try {
      await _store.save(next);
    } catch (e) {
      debugPrint('設定を保存できなかった: $e');
    }
  }
}

final settingsProvider = AsyncNotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);

/// 学習中の試験の試験日。未設定なら null。
final examDateProvider = FutureProvider<Day?>((ref) async {
  final content = await ref.watch(examContentProvider.future);
  final settings = await ref.watch(settingsProvider.future);
  return settings.examDates[content.exam.id];
});
