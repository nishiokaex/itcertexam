import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'exam_progress.dart';
import 'progress_codec.dart';

/// 試験ごとの学習データを端末に読み書きする。
class ProgressStore {
  const ProgressStore(this._preferences);

  final SharedPreferencesAsync _preferences;

  static const _keyPrefix = 'itcertexam.progress.';

  static String keyFor(String examId) => '$_keyPrefix$examId';

  /// 学習データを保存している全試験のキー。読めなければ投げる。
  Future<List<String>> savedKeys() async => [
    for (final key in await _preferences.getKeys())
      if (key.startsWith(_keyPrefix)) key,
  ];

  /// 読めなければ未学習として返す。投げない。
  Future<ExamProgress> load(String examId) async {
    try {
      return ProgressCodec.decode(await _preferences.getString(keyFor(examId)));
    } catch (e) {
      debugPrint('学習データを読めなかった: $e');
      return ExamProgress.empty;
    }
  }

  Future<void> save(String examId, ExamProgress progress) =>
      _preferences.setString(keyFor(examId), ProgressCodec.encode(progress));

  Future<void> remove(String examId) => _preferences.remove(keyFor(examId));
}
