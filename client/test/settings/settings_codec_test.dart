import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:itcertexam/progress/day.dart';
import 'package:itcertexam/settings/app_settings.dart';
import 'package:itcertexam/settings/settings_codec.dart';

const _settings = AppSettings(
  language: AppLanguage.en,
  examDates: {'clf-c02': Day(2027, 1, 31), 'other': Day(2026, 12, 8)},
  selectedExamId: 'other',
);

Map<String, dynamic> _valid() =>
    jsonDecode(SettingsCodec.encode(_settings)) as Map<String, dynamic>;

/// 壊れた入力は、投げずに既定値になる。
void _expectDefaults(Object? source) {
  final text = source is String ? source : jsonEncode(source);
  final decoded = SettingsCodec.decode(text);
  expect(decoded.language, AppLanguage.system);
  expect(decoded.examDates, isEmpty);
  expect(decoded.selectedExamId, isNull);
}

void main() {
  test('往復すると同じ設定に戻る', () {
    final restored = SettingsCodec.decode(SettingsCodec.encode(_settings));
    expect(restored.language, AppLanguage.en);
    expect(restored.examDates, {
      'clf-c02': const Day(2027, 1, 31),
      'other': const Day(2026, 12, 8),
    });
    expect(restored.selectedExamId, 'other');
  });

  test('保存形式は版・言語・試験IDごとの試験日・選んだ試験', () {
    expect(_valid(), {
      'version': 2,
      'language': 'en',
      'examDates': {'clf-c02': '2027-01-31', 'other': '2026-12-08'},
      'selectedExamId': 'other',
    });
    expect(
      SettingsCodec.encode(AppSettings.defaults),
      isNot(contains('selec')),
    );
  });

  test('版1は、試験を選んでいない設定として読む', () {
    final restored = SettingsCodec.decode(
      jsonEncode(
        _valid()
          ..['version'] = 1
          ..remove('selectedExamId'),
      ),
    );
    expect(restored.language, AppLanguage.en);
    expect(restored.examDates, hasLength(2));
    expect(restored.selectedExamId, isNull);
  });

  test('ほかの設定を変えても、選んだ試験は変わらない', () {
    final changed = _settings
        .withLanguage(AppLanguage.ja)
        .withExamDate('other', null);
    expect(changed.selectedExamId, 'other');
    final switched = changed.withSelectedExam('clf-c02');
    expect(switched.selectedExamId, 'clf-c02');
    expect(switched.language, AppLanguage.ja);
    expect(switched.examDates.keys, ['clf-c02']);
  });

  test('3つの言語の選択をそれぞれ往復できる', () {
    for (final language in AppLanguage.values) {
      final restored = SettingsCodec.decode(
        SettingsCodec.encode(AppSettings(language: language)),
      );
      expect(restored.language, language);
    }
  });

  test('保存が無ければ既定値（端末の言語、試験日なし）', () {
    expect(SettingsCodec.decode(null).language, AppLanguage.system);
    _expectDefaults('');
  });

  test('壊れた JSON は既定値', () {
    _expectDefaults('{"version": 1, broken');
    _expectDefaults('[]');
    _expectDefaults('"text"');
  });

  test('版が違えば既定値', () {
    _expectDefaults({..._valid(), 'version': 3});
    _expectDefaults({..._valid(), 'version': 0});
    _expectDefaults({..._valid(), 'version': '1'});
    _expectDefaults(_valid()..remove('version'));
  });

  test('未知の言語は既定値', () {
    _expectDefaults({..._valid(), 'language': 'fr'});
    _expectDefaults({..._valid(), 'language': 'JA'});
    _expectDefaults({..._valid(), 'language': 1});
  });

  test('型違いや欠けた項目は既定値', () {
    _expectDefaults(_valid()..remove('language'));
    _expectDefaults(_valid()..remove('examDates'));
    _expectDefaults({..._valid(), 'examDates': []});
    _expectDefaults({..._valid(), 'selectedExamId': 1});
    _expectDefaults({
      ..._valid(),
      'examDates': {'clf-c02': 20270131},
    });
  });

  test('存在しない日付や形式違いの試験日は既定値', () {
    for (final bad in ['2026-02-30', '2026-13-01', '2026/12/08', '12-08', '']) {
      _expectDefaults({
        ..._valid(),
        'examDates': {'clf-c02': bad},
      });
    }
  });

  test('未知の項目は無視して読む', () {
    final restored = SettingsCodec.decode(
      jsonEncode({..._valid(), 'future': true}),
    );
    expect(restored.language, AppLanguage.en);
    expect(restored.examDates, hasLength(2));
  });
}
