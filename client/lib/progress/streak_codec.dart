import 'dart:convert';

import '../data/json_fields.dart';
import 'day.dart';
import 'exam_progress.dart';

/// [StreakRecord] と保存用の JSON 文字列の変換。
abstract final class StreakCodec {
  static const version = 1;

  static String encode(StreakRecord streak) => jsonEncode({
    'version': version,
    'count': streak.count,
    if (streak.lastDay case final day?) 'lastDay': day.toString(),
  });

  /// 壊れている、版が違う、値が範囲外のときは0。投げない。
  static StreakRecord decode(String source) {
    try {
      final json = jsonDecode(source);
      if (json is! JsonMap) throw const FormatException('Not an object');
      final found = readField<int>(json, 'version');
      if (found != version) {
        throw FormatException('Unsupported version: $found');
      }
      return parse(json);
    } catch (_) {
      return const StreakRecord();
    }
  }

  /// `count` と `lastDay` を読む。不正なら [FormatException]。
  static StreakRecord parse(JsonMap json) {
    final count = readField<int>(json, 'count');
    if (count < 0) throw const FormatException('Negative streak');
    return StreakRecord(
      count: count,
      lastDay: readOptionalDay(json, 'lastDay'),
    );
  }
}
