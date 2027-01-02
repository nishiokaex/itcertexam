import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:itcertexam/progress/day.dart';
import 'package:itcertexam/progress/exam_progress.dart';
import 'package:itcertexam/progress/progress_codec.dart';

import 'fixtures.dart';

const _progress = ExamProgress(
  sections: {
    'iam': SectionRecord(mastery: 2, reviewFrom: Day(2026, 12, 8)),
    'ec2': SectionRecord(mastery: 0),
  },
  wrongStreaks: {'q0003': 1, 'q0001': 0},
  bookmarkedQuestionIds: {'q0009', 'q0002'},
);

Map<String, dynamic> _valid() =>
    jsonDecode(ProgressCodec.encode(_progress)) as Map<String, dynamic>;

/// 壊れた入力は、投げずに空のデータになる。
void _expectEmpty(Object? source) {
  final text = source is String ? source : jsonEncode(source);
  expect(encoded(ProgressCodec.decode(text)), encoded(ExamProgress.empty));
}

void main() {
  test('往復すると同じデータに戻る', () {
    final restored = ProgressCodec.decode(ProgressCodec.encode(_progress));
    expect(restored.sections.keys, {'iam', 'ec2'});
    expect(restored.sections['iam']!.mastery, 2);
    expect(restored.sections['iam']!.reviewFrom, const Day(2026, 12, 8));
    expect(restored.sections['ec2']!.reviewFrom, isNull);
    expect(restored.wrongStreaks, {'q0001': 0, 'q0003': 1});
    expect(restored.bookmarkedQuestionIds, {'q0002', 'q0009'});
    expect(encoded(restored), encoded(_progress));
  });

  test('版つきの JSON で、日付は yyyy-MM-dd', () {
    final json = _valid();
    expect(json['version'], ProgressCodec.version);
    expect((json['sections'] as Map)['iam'], {
      'mastery': 2,
      'reviewFrom': '2026-12-08',
    });
    expect(json.containsKey('streak'), isFalse, reason: '全試験で1つの保存データに持つ');
  });

  test('空のデータも往復できる', () {
    final restored = ProgressCodec.decode(
      ProgressCodec.encode(ExamProgress.empty),
    );
    expect(restored.sections, isEmpty);
    expect(restored.wrongStreaks, isEmpty);
    expect(restored.bookmarkedQuestionIds, isEmpty);
  });

  test('保存データが無い（null）なら空', () {
    expect(ProgressCodec.decode(null).sections, isEmpty);
  });

  test('版1は、間違えた問題を連続正解0回として読み、ブックマークは空', () {
    final restored = ProgressCodec.decode(
      jsonEncode({
        'version': 1,
        'sections': {
          'iam': {'mastery': 2, 'reviewFrom': '2026-12-08'},
        },
        'wrongQuestionIds': ['q0003', 'q0001'],
        'streak': {'count': 3, 'lastDay': '2026-12-08'},
      }),
    );
    expect(restored.wrongStreaks, {'q0001': 0, 'q0003': 0});
    expect(restored.bookmarkedQuestionIds, isEmpty);
    expect(restored.sections['iam']!.mastery, 2);
    expect(jsonDecode(encoded(restored))['version'], 3);
  });

  test('版2は、ストリークのほかをそのまま読む', () {
    final json = _valid()
      ..['version'] = 2
      ..['streak'] = {'count': 3, 'lastDay': '2026-12-08'};
    final restored = ProgressCodec.decode(jsonEncode(json));
    expect(encoded(restored), encoded(_progress));
  });

  group('旧版のストリーク', () {
    StreakRecord? read(Object? streak, {Object? version = 2}) =>
        ProgressCodec.decodeLegacyStreak(
          jsonEncode({'version': version, 'sections': {}, 'streak': streak}),
        );

    test('版1と版2から読む', () {
      for (final version in [1, 2]) {
        final streak = read({
          'count': 3,
          'lastDay': '2026-12-08',
        }, version: version)!;
        expect((streak.count, streak.lastDay), (3, const Day(2026, 12, 8)));
      }
      expect(read({'count': 0})!.lastDay, isNull);
    });

    test('版3、壊れたデータ、範囲外の値は無し', () {
      expect(read({'count': 3, 'lastDay': '2026-12-08'}, version: 3), isNull);
      expect(read(3), isNull);
      expect(read({'count': -1}), isNull);
      expect(read({'count': 1.5}), isNull);
      for (final bad in ['2026-02-30', 'yesterday', 20261208]) {
        expect(read({'count': 1, 'lastDay': bad}), isNull, reason: '$bad');
      }
      expect(ProgressCodec.decodeLegacyStreak(null), isNull);
      expect(ProgressCodec.decodeLegacyStreak('{broken'), isNull);
      expect(ProgressCodec.decodeLegacyStreak('[]'), isNull);
    });
  });

  test('版1の壊れたデータは空', () {
    _expectEmpty({
      'version': 1,
      'sections': {},
      'wrongQuestionIds': 'q1',
      'streak': {'count': 0},
    });
  });

  test('新しすぎる版や不明な版は空', () {
    _expectEmpty({..._valid(), 'version': 4});
    _expectEmpty({..._valid(), 'version': 0});
    _expectEmpty({..._valid(), 'version': '2'});
    _expectEmpty(_valid()..remove('version'));
  });

  test('壊れた JSON や JSON の形でない文字列は空', () {
    _expectEmpty('');
    _expectEmpty('{"version": 2, ');
    _expectEmpty('not json');
    _expectEmpty('[1, 2]');
    _expectEmpty('"text"');
    _expectEmpty('null');
  });

  test('型が違うと空', () {
    _expectEmpty({..._valid(), 'sections': []});
    _expectEmpty({
      ..._valid(),
      'wrongStreaks': ['q1'],
    });
    _expectEmpty({
      ..._valid(),
      'wrongStreaks': {'q1': '1'},
    });
    _expectEmpty({..._valid(), 'bookmarkedQuestionIds': 'q1'});
    _expectEmpty({
      ..._valid(),
      'bookmarkedQuestionIds': [1],
    });
    _expectEmpty({
      ..._valid(),
      'sections': {'a': 'x'},
    });
    _expectEmpty({
      ..._valid(),
      'sections': {
        'a': {'mastery': '1'},
      },
    });
  });

  test('必須の項目が無いと空', () {
    for (final key in ['sections', 'wrongStreaks', 'bookmarkedQuestionIds']) {
      _expectEmpty(_valid()..remove(key));
    }
  });

  test('範囲外の連続正解の回数は空', () {
    for (final streak in [-1, 2, 99]) {
      _expectEmpty({
        ..._valid(),
        'wrongStreaks': {'q1': streak},
      });
    }
  });

  test('範囲外の習熟度・ストリーク・日付は空', () {
    for (final mastery in [-1, 4, 99]) {
      _expectEmpty({
        ..._valid(),
        'sections': {
          'a': {'mastery': mastery},
        },
      });
    }
    for (final bad in ['2026-02-30', '2026-13-01', '2026-1-1', 'yesterday']) {
      _expectEmpty({
        ..._valid(),
        'sections': {
          'a': {'mastery': 1, 'reviewFrom': bad},
        },
      });
    }
  });

  test('未知の項目は無視して読む', () {
    final json = _valid()..['mockExams'] = [1, 2];
    final restored = ProgressCodec.decode(jsonEncode(json));
    expect(restored.sections['iam']!.mastery, 2);
  });
}
