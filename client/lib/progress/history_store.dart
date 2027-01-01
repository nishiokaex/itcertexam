import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'answer_history.dart';
import 'history_codec.dart';

/// 試験ごとの解答の記録を端末に読み書きする。
class HistoryStore {
  const HistoryStore(this._preferences);

  final SharedPreferencesAsync _preferences;

  static String keyFor(String examId) => 'itcertexam.history.$examId';

  /// 読めなければ記録なしとして返す。投げない。
  Future<AnswerHistory> load(String examId) async {
    try {
      return HistoryCodec.decode(await _preferences.getString(keyFor(examId)));
    } catch (e) {
      debugPrint('解答の記録を読めなかった: $e');
      return AnswerHistory.empty;
    }
  }

  Future<void> save(String examId, AnswerHistory history) =>
      _preferences.setString(keyFor(examId), HistoryCodec.encode(history));

  Future<void> remove(String examId) => _preferences.remove(keyFor(examId));
}
