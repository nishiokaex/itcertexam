typedef JsonMap = Map<String, dynamic>;

T readField<T>(JsonMap json, String key) {
  if (!json.containsKey(key)) {
    throw FormatException('Missing required key "$key"');
  }
  final value = json[key];
  if (value is! T) {
    throw FormatException('Key "$key" must be $T but was ${value.runtimeType}');
  }
  return value;
}

List<T> readList<T>(JsonMap json, String key) {
  final list = readField<List<dynamic>>(json, key);
  for (final item in list) {
    if (item is! T) {
      throw FormatException(
        'Items of "$key" must be $T but one was ${item.runtimeType}',
      );
    }
  }
  return list.cast<T>();
}

void checkSchemaVersion(JsonMap json) {
  final version = readField<int>(json, 'schemaVersion');
  if (version != 1) {
    throw FormatException('Unsupported "schemaVersion": $version');
  }
}
