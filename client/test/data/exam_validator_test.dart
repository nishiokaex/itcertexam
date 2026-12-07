import 'package:flutter_test/flutter_test.dart';
import 'package:itcertexam/data/exam.dart';
import 'package:itcertexam/data/exam_content.dart';
import 'package:itcertexam/data/exam_validator.dart';
import 'package:itcertexam/data/question.dart';

import 'fixtures.dart';

// 正しいデータから1か所だけ壊し、検証がそれを見つけることを確かめる。
ExamContent content({
  void Function(Map<String, dynamic> exam)? breakExam,
  void Function(Map<String, dynamic> question)? breakQuestion,
}) {
  final exam = examJson();
  final question = questionJson();
  breakExam?.call(exam);
  breakQuestion?.call(question);
  return ExamContent(
    exam: Exam.fromJson(exam),
    questions: [Question.fromJson(question)],
  );
}

Map<String, dynamic> chapter(Map<String, dynamic> exam) =>
    (exam['chapters'] as List).single as Map<String, dynamic>;

void main() {
  test('正しいデータでは問題点が無い', () {
    expect(validateExamContent(content()), isEmpty);
  });

  test('試験IDの重複を見つける', () {
    expect(validateExamIndex(const ExamIndex(['a', 'b'])), isEmpty);
    expect(validateExamIndex(const ExamIndex(['a', 'b', 'a'])), hasLength(1));
  });

  test('章IDの重複を見つける', () {
    final broken = content(
      breakExam: (exam) {
        final chapters = exam['chapters'] as List;
        chapters.add(<String, dynamic>{...chapters.single, 'sections': []});
      },
    );
    expect(checkUniqueIds(broken), [contains('chapter id "basics"')]);
  });

  test('節IDの重複を見つける', () {
    final broken = content(
      breakExam: (exam) {
        final sections = chapter(exam)['sections'] as List;
        sections.add(sections.single);
      },
    );
    expect(checkUniqueIds(broken), [contains('section id "intro"')]);
  });

  test('問題IDの重複を見つける', () {
    final valid = content();
    final broken = ExamContent(
      exam: valid.exam,
      questions: [...valid.questions, ...valid.questions],
    );
    expect(checkUniqueIds(broken), [contains('question id "q0001"')]);
  });

  test('選択肢IDの重複を見つける', () {
    final broken = content(
      breakQuestion: (q) => (q['choices'] as List)[2]['id'] = 'a',
    );
    expect(checkUniqueIds(broken), [contains('choice id "a"')]);
  });

  test('languages の言語が無い本文を見つける', () {
    final missingInChapter = content(
      breakExam: (exam) => (chapter(exam)['title'] as Map).remove('en'),
    );
    expect(checkLanguages(missingInChapter), [
      contains('chapter basics title has no "en"'),
    ]);

    final blankChoiceExplanation = content(
      breakQuestion: (q) =>
          (q['choices'] as List).first['explanation']['ja'] = ' ',
    );
    expect(checkLanguages(blankChoiceExplanation), [
      contains('choice a explanation has no "ja"'),
    ]);
  });

  test('languages に無い言語は対象外で、languages が空なら見つける', () {
    expect(
      checkLanguages(content(breakExam: (e) => e['languages'] = ['ja'])),
      isEmpty,
    );
    expect(
      checkLanguages(content(breakExam: (e) => e['languages'] = [])),
      hasLength(1),
    );
  });

  test('存在しない節IDを見つける', () {
    final broken = content(breakQuestion: (q) => q['sectionId'] = 'nowhere');
    expect(checkSectionIds(broken), [contains('"nowhere"')]);
  });

  test('選択肢に無い正答IDを見つける', () {
    final broken = content(breakQuestion: (q) => q['answerIds'] = ['z']);
    expect(checkAnswerIds(broken), [contains('"z"')]);
  });

  test('正答が無い問題を見つける', () {
    final broken = content(
      breakQuestion: (q) => q
        ..['type'] = 'multiple'
        ..['answerIds'] = [],
    );
    expect(checkAnswerIds(broken), [contains('no answer')]);
  });

  test('single で正答が2件の問題を見つけ、multiple は対象外', () {
    expect(
      checkSingleAnswer(
        content(breakQuestion: (q) => q['answerIds'] = ['a', 'b']),
      ),
      [contains('2 answers')],
    );
    expect(
      checkSingleAnswer(
        content(
          breakQuestion: (q) => q
            ..['type'] = 'multiple'
            ..['answerIds'] = ['a', 'b'],
        ),
      ),
      isEmpty,
    );
  });

  test('参照URLが無い問題を見つける', () {
    final broken = content(breakQuestion: (q) => q['references'] = []);
    expect(checkReferences(broken), [contains('no reference')]);
  });

  test('https でない参照URLを見つける', () {
    for (final url in ['http://example.com/doc', '', 'docs.aws.amazon.com']) {
      final broken = content(breakQuestion: (q) => q['references'] = [url]);
      expect(checkReferences(broken), hasLength(1), reason: url);
    }
  });

  test('配点の合計が100でない試験を見つける', () {
    final broken = content(breakExam: (exam) => chapter(exam)['weight'] = 90);
    expect(checkChapterWeights(broken), [contains('90')]);
  });
}
