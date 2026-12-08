import 'day.dart';
import 'progress_rules.dart';

class SectionRecord {
  const SectionRecord({required this.mastery, this.reviewFrom})
    : assert(0 <= mastery && mastery <= ProgressRules.maxMastery);

  final int mastery;

  /// 復習の基準日。習熟度0なら null。
  final Day? reviewFrom;
}

class StreakRecord {
  const StreakRecord({this.count = 0, this.lastDay});

  final int count;

  /// 最後に演習を終えた日。
  final Day? lastDay;
}

/// 1試験の保存データ。不変で、更新は [ProgressRules.recordPractice] が新しい値を返す。
class ExamProgress {
  const ExamProgress({
    this.sections = const {},
    this.wrongQuestionIds = const {},
    this.streak = const StreakRecord(),
  });

  static const empty = ExamProgress();

  /// キーは節ID。無ければ未学習。
  final Map<String, SectionRecord> sections;
  final Set<String> wrongQuestionIds;
  final StreakRecord streak;
}
