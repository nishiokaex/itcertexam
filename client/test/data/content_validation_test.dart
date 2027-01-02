import 'package:flutter_test/flutter_test.dart';
import 'package:itcertexam/data/content_repository.dart';
import 'package:itcertexam/data/exam.dart';
import 'package:itcertexam/data/exam_content.dart';
import 'package:itcertexam/data/exam_validator.dart';

// assets/content/ の全試験を exams.json から列挙して、data-design.md 6章を検証する。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<String> examIds;
  late List<ExamContent> contents;

  setUpAll(() async {
    final repository = ContentRepository();
    examIds = await repository.loadExamIds();
    contents = [for (final id in examIds) await repository.loadExam(id)];
  });

  List<String> errorsOfAllExams(List<String> Function(ExamContent) check) => [
    for (final content in contents) ...check(content),
  ];

  test('exams.json に試験が1件以上ある', () {
    expect(contents, isNotEmpty);
  });

  test('exams.json の試験IDに重複がない', () {
    expect(validateExamIndex(ExamIndex(examIds)), isEmpty);
  });

  test('exams.json の id、フォルダ名、exam.json の id が一致する', () {
    // loadExam は exams.json の id をフォルダ名として読む。
    expect([for (final c in contents) c.exam.id], examIds);
  });

  test('章・節・問題・選択肢のIDに重複がない', () {
    expect(errorsOfAllExams(checkUniqueIds), isEmpty);
  });

  test('languages の全言語の本文がある', () {
    expect(errorsOfAllExams(checkLanguages), isEmpty);
  });

  test('問題の節IDが存在する', () {
    expect(errorsOfAllExams(checkSectionIds), isEmpty);
  });

  test('正答IDが選択肢に存在する', () {
    expect(errorsOfAllExams(checkAnswerIds), isEmpty);
  });

  test('single の問題は正答が1件', () {
    expect(errorsOfAllExams(checkSingleAnswer), isEmpty);
  });

  test('参照URLがあり、すべて https', () {
    expect(errorsOfAllExams(checkReferences), isEmpty);
  });

  test('各試験の章の配点の合計が100', () {
    expect(errorsOfAllExams(checkChapterWeights), isEmpty);
  });

  for (final examId in ['aws-clf-c02', 'aws-saa-c03']) {
    test('$examId の問題は選択肢が4件', () {
      final content = contents.singleWhere((c) => c.exam.id == examId);
      for (final q in content.questions) {
        expect(q.choices, hasLength(4), reason: q.id);
      }
    });
  }
}
