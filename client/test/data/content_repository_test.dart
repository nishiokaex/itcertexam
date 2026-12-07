import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itcertexam/data/content_repository.dart';

import 'fixtures.dart';

class _MapBundle extends CachingAssetBundle {
  _MapBundle(this.files);

  final Map<String, Object> files;

  @override
  Future<ByteData> load(String key) async {
    final file = files[key];
    if (file == null) throw StateError('Not found: $key');
    final bytes = utf8.encode(jsonEncode(file));
    return ByteData.sublistView(bytes);
  }
}

Map<String, dynamic> questionFile(List<String> ids) => {
  'schemaVersion': 1,
  'questions': [for (final id in ids) questionJson()..['id'] = id],
};

void main() {
  test('exams.json から試験IDの一覧を読む', () async {
    final repository = ContentRepository(
      bundle: _MapBundle({
        'assets/content/exams.json': {
          'schemaVersion': 1,
          'exams': [
            {'id': 'sample-exam'},
          ],
        },
      }),
    );
    expect(await repository.loadExamIds(), ['sample-exam']);
  });

  test('questionFiles の全ファイルを順番どおりに結合する', () async {
    final repository = ContentRepository(
      bundle: _MapBundle({
        'assets/content/sample-exam/exam.json': examJson()
          ..['questionFiles'] = ['part1.json', 'part2.json'],
        'assets/content/sample-exam/part1.json': questionFile(['q1', 'q2']),
        'assets/content/sample-exam/part2.json': questionFile(['q3']),
      }),
    );
    final content = await repository.loadExam('sample-exam');
    expect(content.exam.id, 'sample-exam');
    expect(content.questions.map((q) => q.id), ['q1', 'q2', 'q3']);
  });

  test('exam.json の id がフォルダ名と違えば FormatException', () async {
    final repository = ContentRepository(
      bundle: _MapBundle({
        'assets/content/other-folder/exam.json': examJson(),
        'assets/content/other-folder/questions.json': questionFile(['q1']),
      }),
    );
    await expectLater(
      repository.loadExam('other-folder'),
      throwsA(isA<FormatException>()),
    );
  });

  test('JSON がオブジェクトでなければ FormatException', () async {
    final repository = ContentRepository(
      bundle: _MapBundle({
        'assets/content/exams.json': ['not', 'an', 'object'],
      }),
    );
    await expectLater(
      repository.loadExamIds(),
      throwsA(isA<FormatException>()),
    );
  });
}
