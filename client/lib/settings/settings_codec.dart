import 'dart:convert';

import '../data/json_fields.dart';
import '../progress/day.dart';
import 'app_settings.dart';

/// [AppSettings] と保存用の JSON 文字列の変換。
/// 版を上げるときは、[decode] に古い版から新しい版への変換を足す。
/// 版1には `selectedExamId` が無いので、試験を選んでいない設定として読む。
abstract final class SettingsCodec {
  static const version = 2;

  static String encode(AppSettings settings) => jsonEncode({
    'version': version,
    'language': settings.language.name,
    'examDates': {
      for (final id in settings.examDates.keys.toList()..sort())
        id: settings.examDates[id].toString(),
    },
    'selectedExamId': ?settings.selectedExamId,
  });

  /// 無い、壊れている、版が違う、値が範囲外のときは既定値。投げない。
  static AppSettings decode(String? source) {
    if (source == null) return AppSettings.defaults;
    try {
      return _parse(_readJson(source));
    } catch (_) {
      return AppSettings.defaults;
    }
  }

  static JsonMap _readJson(String source) {
    final json = jsonDecode(source);
    if (json is! JsonMap) throw const FormatException('Not an object');
    return json;
  }

  static AppSettings _parse(JsonMap json) {
    final found = readField<int>(json, 'version');
    if (found != version && found != 1) {
      throw FormatException('Unsupported version: $found');
    }
    final name = readField<String>(json, 'language');
    final language = AppLanguage.values.firstWhere(
      (l) => l.name == name,
      orElse: () => throw FormatException('Unknown language: $name'),
    );
    final examDates = readField<JsonMap>(json, 'examDates');
    return AppSettings(
      language: language,
      examDates: {
        for (final id in examDates.keys) id: Day.parse(examDates[id] as String),
      },
      selectedExamId: found != 1 && json.containsKey('selectedExamId')
          ? readField<String>(json, 'selectedExamId')
          : null,
    );
  }
}
