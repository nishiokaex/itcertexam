import 'exam.dart';
import 'question.dart';

/// 1つの試験の章・節と、全問題ファイルを結合した問題。
class ExamContent {
  const ExamContent({required this.exam, required this.questions});

  final Exam exam;
  final List<Question> questions;
}
