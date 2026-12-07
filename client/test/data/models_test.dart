import 'package:flutter_test/flutter_test.dart';
import 'package:itcertexam/data/exam.dart';
import 'package:itcertexam/data/question.dart';

import 'fixtures.dart';

Matcher formatExceptionMentioning(String text) => throwsA(
  isA<FormatException>().having((e) => e.message, 'message', contains(text)),
);

void main() {
  group('ExamIndex.fromJson', () {
    test('試験IDの一覧を読む', () {
      final index = ExamIndex.fromJson({
        'schemaVersion': 1,
        'exams': [
          {'id': 'a'},
          {'id': 'b'},
        ],
      });
      expect(index.examIds, ['a', 'b']);
    });

    test('schemaVersion が 1 以外なら FormatException', () {
      expect(
        () => ExamIndex.fromJson({'schemaVersion': 2, 'exams': []}),
        formatExceptionMentioning('schemaVersion'),
      );
    });
  });

  group('Exam.fromJson', () {
    test('章と節を順番どおりに読む', () {
      final exam = Exam.fromJson(examJson());
      expect(exam.id, 'sample-exam');
      expect(exam.code, 'SMP-01');
      expect(exam.vendor, 'Sample');
      expect(exam.title.values, {'ja': 'サンプル試験', 'en': 'Sample Exam'});
      expect(exam.languages, ['ja', 'en']);
      expect(exam.questionFiles, ['questions.json']);
      expect(exam.chapters.single.id, 'basics');
      expect(exam.chapters.single.weight, 100);
      expect(exam.chapters.single.sections.single.id, 'intro');
      expect(exam.chapters.single.sections.single.title.values['en'], 'Intro');
    });

    test('schemaVersion が 1 以外なら FormatException', () {
      expect(
        () => Exam.fromJson(examJson()..['schemaVersion'] = 2),
        formatExceptionMentioning('schemaVersion'),
      );
    });

    test('schemaVersion が無ければ FormatException', () {
      expect(
        () => Exam.fromJson(examJson()..remove('schemaVersion')),
        formatExceptionMentioning('schemaVersion'),
      );
    });

    test('必須キーが無ければキー名入りの FormatException', () {
      expect(
        () => Exam.fromJson(examJson()..remove('languages')),
        formatExceptionMentioning('languages'),
      );
    });

    test('入れ子の必須キーが無くても FormatException', () {
      final json = examJson();
      (json['chapters'] as List).single.remove('weight');
      expect(() => Exam.fromJson(json), formatExceptionMentioning('weight'));
    });

    test('型が違えばキー名入りの FormatException', () {
      final json = examJson();
      (json['chapters'] as List).single['weight'] = '100';
      expect(() => Exam.fromJson(json), formatExceptionMentioning('weight'));
    });

    test('リストの要素の型が違えば FormatException', () {
      expect(
        () => Exam.fromJson(examJson()..['languages'] = ['ja', 1]),
        formatExceptionMentioning('languages'),
      );
    });
  });

  group('Question.fromJson', () {
    test('問題、選択肢、正答、解説、参照を読む', () {
      final q = Question.fromJson(questionJson());
      expect(q.id, 'q0001');
      expect(q.sectionId, 'intro');
      expect(q.type, QuestionType.single);
      expect(q.question.values['ja'], '問題');
      expect(q.choices.map((c) => c.id), ['a', 'b', 'c']);
      expect(q.choices[1].text.values['en'], 'Choice b');
      expect(q.choices[1].explanation.values['ja'], '解説b');
      expect(q.answerIds, ['b']);
      expect(q.explanation.values['en'], 'Overall');
      expect(q.references, ['https://example.com/doc']);
    });

    test('multiple を読める', () {
      final q = Question.fromJson(questionJson()..['type'] = 'multiple');
      expect(q.type, QuestionType.multiple);
    });

    test('未知の type は FormatException', () {
      expect(
        () => Question.fromJson(questionJson()..['type'] = 'ordering'),
        formatExceptionMentioning('type'),
      );
    });

    test('必須キーが無ければキー名入りの FormatException', () {
      expect(
        () => Question.fromJson(questionJson()..remove('answerIds')),
        formatExceptionMentioning('answerIds'),
      );
    });

    test('選択肢の必須キーが無くても FormatException', () {
      final json = questionJson();
      (json['choices'] as List).first.remove('explanation');
      expect(
        () => Question.fromJson(json),
        formatExceptionMentioning('explanation'),
      );
    });
  });

  group('questionsFromJson', () {
    test('問題の一覧を読む', () {
      final questions = questionsFromJson({
        'schemaVersion': 1,
        'questions': [questionJson()],
      });
      expect(questions.single.id, 'q0001');
    });

    test('schemaVersion が 1 以外なら FormatException', () {
      expect(
        () => questionsFromJson({'schemaVersion': 0, 'questions': []}),
        formatExceptionMentioning('schemaVersion'),
      );
    });
  });
}
