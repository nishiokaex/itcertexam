import 'dart:convert';

import 'package:flutter/services.dart';

import 'exam.dart';
import 'exam_content.dart';
import 'json_fields.dart';
import 'question.dart';

/// assets/content/ から試験の一覧と、試験ごとの章・節・問題を読む。
class ContentRepository {
  ContentRepository({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  static const _root = 'assets/content';

  final AssetBundle _bundle;

  Future<List<String>> loadExamIds() async =>
      ExamIndex.fromJson(await _loadJson('$_root/exams.json')).examIds;

  /// 章・節までの試験の定義。問題は読まない。
  Future<Exam> loadExamDefinition(String examId) async {
    final exam = Exam.fromJson(await _loadJson('$_root/$examId/exam.json'));
    // 学習データの保存キーは試験IDを含むので、フォルダ名とずれたまま読ませない。
    if (exam.id != examId) {
      throw FormatException(
        'Key "id" is "${exam.id}" but the folder is "$examId"',
      );
    }
    return exam;
  }

  Future<ExamContent> loadExam(String examId) async {
    final exam = await loadExamDefinition(examId);
    final files = await Future.wait([
      for (final file in exam.questionFiles) _loadJson('$_root/$examId/$file'),
    ]);
    return ExamContent(
      exam: exam,
      questions: [for (final file in files) ...questionsFromJson(file)],
    );
  }

  Future<JsonMap> _loadJson(String path) async {
    final String source;
    try {
      source = await _bundle.loadString(path);
    } catch (_) {
      // 失敗も AssetBundle に残るので消す。残すと、再試行しても読み直さない。
      _bundle.evict(path);
      rethrow;
    }
    final decoded = jsonDecode(source);
    if (decoded is! JsonMap) {
      throw FormatException('$path must be a JSON object');
    }
    return decoded;
  }
}
