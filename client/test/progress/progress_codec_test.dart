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
  wrongQuestionIds: {'q0003', 'q0001'},
  streak: StreakRecord(count: 3, lastDay: Day(2026, 12, 8)),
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
    expect(restored.wrongQuestionIds, {'q0001', 'q0003'});
    expect(restored.streak.count, 3);
    expect(restored.streak.lastDay, const Day(2026, 12, 8));
    expect(encoded(restored), encoded(_progress));
  });

  test('版つきの JSON で、日付は yyyy-MM-dd', () {
    final json = _valid();
    expect(json['version'], ProgressCodec.version);
    expect((json['sections'] as Map)['iam'], {
      'mastery': 2,
      'reviewFrom': '2026-12-08',
    });
    expect((json['streak'] as Map)['lastDay'], '2026-12-08');
  });

  test('空のデータも往復できる', () {
    final restored = ProgressCodec.decode(
      ProgressCodec.encode(ExamProgress.empty),
    );
    expect(restored.sections, isEmpty);
    expect(restored.wrongQuestionIds, isEmpty);
    expect(restored.streak.count, 0);
    expect(restored.streak.lastDay, isNull);
  });

  test('保存データが無い（null）なら空', () {
    expect(ProgressCodec.decode(null).sections, isEmpty);
  });

  test('版が違うと空', () {
    _expectEmpty({..._valid(), 'version': 2});
    _expectEmpty({..._valid(), 'version': 0});
    _expectEmpty({..._valid(), 'version': '1'});
    _expectEmpty(_valid()..remove('version'));
  });

  test('壊れた JSON や JSON の形でない文字列は空', () {
    _expectEmpty('');
    _expectEmpty('{"version": 1, ');
    _expectEmpty('not json');
    _expectEmpty('[1, 2]');
    _expectEmpty('"text"');
    _expectEmpty('null');
  });

  test('型が違うと空', () {
    _expectEmpty({..._valid(), 'sections': []});
    _expectEmpty({..._valid(), 'wrongQuestionIds': 'q1'});
    _expectEmpty({
      ..._valid(),
      'wrongQuestionIds': [1],
    });
    _expectEmpty({..._valid(), 'streak': 3});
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
    _expectEmpty({
      ..._valid(),
      'streak': {'count': 1.5},
    });
    _expectEmpty({
      ..._valid(),
      'streak': {'count': 1, 'lastDay': 20261208},
    });
  });

  test('必須の項目が無いと空', () {
    for (final key in ['sections', 'wrongQuestionIds', 'streak']) {
      _expectEmpty(_valid()..remove(key));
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
    _expectEmpty({
      ..._valid(),
      'streak': {'count': -1},
    });
    for (final bad in ['2026-02-30', '2026-13-01', '2026-1-1', 'yesterday']) {
      _expectEmpty({
        ..._valid(),
        'streak': {'count': 1, 'lastDay': bad},
      });
      _expectEmpty({
        ..._valid(),
        'sections': {
          'a': {'mastery': 1, 'reviewFrom': bad},
        },
      });
    }
  });

  test('未知の項目は無視して読む', () {
    final json = _valid()
      ..['mockExams'] = [1, 2]
      ..['streak'] = {'count': 2, 'lastDay': '2026-12-08', 'best': 9};
    final restored = ProgressCodec.decode(jsonEncode(json));
    expect(restored.streak.count, 2);
    expect(restored.sections['iam']!.mastery, 2);
  });
}
