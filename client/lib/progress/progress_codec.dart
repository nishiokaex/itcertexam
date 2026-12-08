import 'dart:convert';

import '../data/json_fields.dart';
import 'day.dart';
import 'exam_progress.dart';
import 'progress_rules.dart';

/// [ExamProgress] と保存用の JSON 文字列の変換。
/// 版を上げるときは、[decode] に古い版から新しい版への変換を足す。
abstract final class ProgressCodec {
  static const version = 1;

  static String encode(ExamProgress progress) => jsonEncode({
    'version': version,
    'sections': {
      for (final id in progress.sections.keys.toList()..sort())
        id: {
          'mastery': progress.sections[id]!.mastery,
          if (progress.sections[id]!.reviewFrom case final from?)
            'reviewFrom': from.toString(),
        },
    },
    'wrongQuestionIds': progress.wrongQuestionIds.toList()..sort(),
    'streak': {
      'count': progress.streak.count,
      if (progress.streak.lastDay case final day?) 'lastDay': day.toString(),
    },
  });

  /// 無い、壊れている、版が違う、値が範囲外のときは空のデータ。投げない。
  static ExamProgress decode(String? source) {
    if (source == null) return ExamProgress.empty;
    try {
      return _parse(_readJson(source));
    } catch (_) {
      return ExamProgress.empty;
    }
  }

  static JsonMap _readJson(String source) {
    final json = jsonDecode(source);
    if (json is! JsonMap) throw const FormatException('Not an object');
    return json;
  }

  static ExamProgress _parse(JsonMap json) {
    final found = readField<int>(json, 'version');
    if (found != version) throw FormatException('Unsupported version: $found');
    final sections = readField<JsonMap>(json, 'sections');
    final streak = readField<JsonMap>(json, 'streak');
    final count = readField<int>(streak, 'count');
    if (count < 0) throw const FormatException('Negative streak');
    return ExamProgress(
      sections: {
        for (final MapEntry(:key, :value) in sections.entries)
          key: _parseSection(value),
      },
      wrongQuestionIds: readList<String>(json, 'wrongQuestionIds').toSet(),
      streak: StreakRecord(count: count, lastDay: _readDay(streak, 'lastDay')),
    );
  }

  static SectionRecord _parseSection(Object? value) {
    if (value is! JsonMap) throw const FormatException('Section not an object');
    final mastery = readField<int>(value, 'mastery');
    if (mastery < 0 || mastery > ProgressRules.maxMastery) {
      throw FormatException('Mastery out of range: $mastery');
    }
    return SectionRecord(
      mastery: mastery,
      reviewFrom: _readDay(value, 'reviewFrom'),
    );
  }

  static Day? _readDay(JsonMap json, String key) =>
      json.containsKey(key) ? Day.parse(readField<String>(json, key)) : null;
}
