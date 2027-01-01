import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:itcertexam/progress/answer_history.dart';
import 'package:itcertexam/progress/history_codec.dart';

final _history = AnswerHistory([
  PracticeRecord(
    finishedAt: DateTime.utc(2026, 12, 8, 3),
    kind: PracticeKind.section,
    answers: const [
      AnswerRecord(questionId: 'q0001', choiceId: 'b', isCorrect: true),
      AnswerRecord(questionId: 'q0002', choiceId: 'a', isCorrect: false),
    ],
  ),
  PracticeRecord(
    finishedAt: DateTime.utc(2026, 12, 9, 3),
    kind: PracticeKind.due,
    answers: const [
      AnswerRecord(questionId: 'q0001', choiceId: 'c', isCorrect: false),
    ],
  ),
]);

/// 1件だけの保存データ。[change] で項目を差し替える。
String _source([Map<String, Object?> change = const {}]) => jsonEncode({
  'version': 1,
  'records': [
    {
      'at': '2026-12-08T03:00:00.000Z',
      'kind': 'section',
      'answers': [
        ['q0001', 'b', true],
      ],
      ...change,
    },
  ],
});

void main() {
  test('設計書どおりの形で保存し、往復すると同じデータに戻る', () {
    final source = HistoryCodec.encode(_history);
    expect(jsonDecode(source), {
      'version': 1,
      'records': [
        {
          'at': '2026-12-08T03:00:00.000Z',
          'kind': 'section',
          'answers': [
            ['q0001', 'b', true],
            ['q0002', 'a', false],
          ],
        },
        {
          'at': '2026-12-09T03:00:00.000Z',
          'kind': 'due',
          'answers': [
            ['q0001', 'c', false],
          ],
        },
      ],
    });
    final restored = HistoryCodec.decode(source);
    expect(HistoryCodec.encode(restored), source);
    expect(restored.records.first.finishedAt, DateTime.utc(2026, 12, 8, 3));
  });

  test('無い、空、正しい1件', () {
    expect(HistoryCodec.decode(null).records, isEmpty);
    expect(
      HistoryCodec.decode(HistoryCodec.encode(AnswerHistory.empty)).records,
      isEmpty,
    );
    expect(HistoryCodec.decode(_source()).records, hasLength(1));
  });

  test('壊れたデータ、違う版、違う型、未知の種類は、投げずに空になる', () {
    for (final source in [
      '',
      '{"version": 1, ',
      '[]',
      'null',
      '{"version": 2, "records": []}',
      '{"version": "1", "records": []}',
      '{"records": []}',
      '{"version": 1}',
      '{"version": 1, "records": {}}',
      '{"version": 1, "records": [1]}',
      _source({'at': 'yesterday'}),
      _source({'at': 20261208}),
      _source({'kind': 'mock'}),
      _source({'answers': 'q0001'}),
      _source({
        'answers': [
          ['q0001', 'b'],
        ],
      }),
      _source({
        'answers': [
          ['q0001', 'b', 1],
        ],
      }),
    ]) {
      expect(HistoryCodec.decode(source).records, isEmpty, reason: source);
    }
  });
}
