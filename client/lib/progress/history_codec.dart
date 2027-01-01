import 'dart:convert';

import '../data/json_fields.dart';
import 'answer_history.dart';

/// [AnswerHistory] と保存用の JSON 文字列の変換。
/// 版を上げるときは、[decode] に古い版から新しい版への変換を足す。
abstract final class HistoryCodec {
  static const version = 1;

  static String encode(AnswerHistory history) => jsonEncode({
    'version': version,
    'records': [
      for (final record in history.records)
        {
          'at': record.finishedAt.toUtc().toIso8601String(),
          'kind': record.kind.name,
          'answers': [
            for (final a in record.answers)
              [a.questionId, a.choiceId, a.isCorrect],
          ],
        },
    ],
  });

  /// 無い、壊れている、版が違うときは空の記録。投げない。
  static AnswerHistory decode(String? source) {
    if (source == null) return AnswerHistory.empty;
    try {
      final json = jsonDecode(source);
      if (json is! JsonMap) throw const FormatException('Not an object');
      final found = readField<int>(json, 'version');
      if (found != version) {
        throw FormatException('Unsupported version: $found');
      }
      return AnswerHistory([
        for (final record in readList<JsonMap>(json, 'records'))
          _parseRecord(record),
      ]);
    } catch (_) {
      return AnswerHistory.empty;
    }
  }

  static PracticeRecord _parseRecord(JsonMap json) => PracticeRecord(
    finishedAt: DateTime.parse(readField<String>(json, 'at')).toUtc(),
    kind: PracticeKind.values.byName(readField<String>(json, 'kind')),
    answers: [
      for (final answer in readList<List<dynamic>>(json, 'answers'))
        switch (answer) {
          [
            final String questionId,
            final String choiceId,
            final bool isCorrect,
          ] =>
            AnswerRecord(
              questionId: questionId,
              choiceId: choiceId,
              isCorrect: isCorrect,
            ),
          _ => throw FormatException('Invalid answer: $answer'),
        },
    ],
  );
}
