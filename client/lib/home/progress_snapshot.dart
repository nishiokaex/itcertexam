class SectionProgress {
  const SectionProgress({required this.mastery, this.reviewDue = false})
    : assert(0 <= mastery && mastery <= 3);

  final int mastery;
  final bool reviewDue;
}

/// 学習データ側の入力。#5 でここを実データにする。
class ProgressSnapshot {
  const ProgressSnapshot({
    required this.sections,
    required this.streak,
    required this.gems,
    required this.daysToExam,
    required this.reviewQuestionCount,
  });

  /// キーは節ID。無ければ未学習。
  final Map<String, SectionProgress> sections;
  final int streak;
  final int gems;

  /// null なら試験までの日数を出さない。
  final int? daysToExam;

  /// 続きからの「＋復習N問」。
  final int reviewQuestionCount;
}
