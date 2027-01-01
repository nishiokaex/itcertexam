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

/// 1試験の保存データ。不変で、更新は [ProgressRules] の関数が新しい値を返す。
class ExamProgress {
  const ExamProgress({
    this.sections = const {},
    this.wrongStreaks = const {},
    this.bookmarkedQuestionIds = const {},
    this.streak = const StreakRecord(),
  });

  static const empty = ExamProgress();

  /// キーは節ID。無ければ未学習。
  final Map<String, SectionRecord> sections;

  /// 間違えたままの問題のID → 直近の連続正解の回数。キーの集合が一覧。
  final Map<String, int> wrongStreaks;

  /// ブックマークした問題のID。試験データに無いIDも残す。
  final Set<String> bookmarkedQuestionIds;
  final StreakRecord streak;

  ExamProgress copyWith({
    Map<String, SectionRecord>? sections,
    Map<String, int>? wrongStreaks,
    Set<String>? bookmarkedQuestionIds,
    StreakRecord? streak,
  }) => ExamProgress(
    sections: sections ?? this.sections,
    wrongStreaks: wrongStreaks ?? this.wrongStreaks,
    bookmarkedQuestionIds: bookmarkedQuestionIds ?? this.bookmarkedQuestionIds,
    streak: streak ?? this.streak,
  );

  Set<String> get wrongQuestionIds => wrongStreaks.keys.toSet();
}
