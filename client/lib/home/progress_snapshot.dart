import '../progress/progress_rules.dart';

class SectionProgress {
  const SectionProgress({required this.mastery, this.reviewDue = false})
    : assert(0 <= mastery && mastery <= ProgressRules.maxMastery);

  final int mastery;
  final bool reviewDue;
}

/// 学習データ側の入力。`ProgressRules.snapshot` が保存データから作る。
class ProgressSnapshot {
  const ProgressSnapshot({
    required this.sections,
    required this.streak,
    required this.daysToExam,
    required this.reviewQuestionCount,
  });

  /// キーは節ID。無ければ未学習。
  final Map<String, SectionProgress> sections;
  final int streak;

  /// 試験日が今日なら0。null なら試験までの日数を出さない。
  final int? daysToExam;

  /// 続きからの「＋復習N問」。
  final int reviewQuestionCount;
}
