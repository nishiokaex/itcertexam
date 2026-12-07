import 'json_fields.dart';

/// 言語コードから本文への対応。
class LocalizedText {
  const LocalizedText(this.values);

  factory LocalizedText.fromJson(JsonMap json, String key) {
    final map = readField<JsonMap>(json, key);
    for (final entry in map.entries) {
      if (entry.value is! String) {
        throw FormatException(
          'Key "$key.${entry.key}" must be String but was '
          '${entry.value.runtimeType}',
        );
      }
    }
    return LocalizedText(map.cast<String, String>());
  }

  final Map<String, String> values;

  /// [lang] の本文。無ければ [fallbackLanguages] の順に探す。
  String resolve(String lang, List<String> fallbackLanguages) {
    for (final candidate in [lang, ...fallbackLanguages]) {
      final text = values[candidate];
      if (text != null) return text;
    }
    throw StateError(
      'No text for "$lang" or fallbacks $fallbackLanguages in $values',
    );
  }
}
