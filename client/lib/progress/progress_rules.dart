import 'dart:math';

import '../data/exam.dart';
import '../data/question.dart';
import '../home/progress_snapshot.dart';
import '../practice/practice_session.dart';
import 'day.dart';
import 'exam_progress.dart';

/// ui.md 6章の進行ルール。値と判定をここに集め、画面にも保存にも依存しない。
abstract final class ProgressRules {
  /// 習熟度が上がる正答率（%）。
  static const passPercent = 80;
  static const maxMastery = 3;

  /// 節が完了になる習熟度。
  static const completedMastery = 1;

  /// 復習時期になるまでの日数。習熟度1, 2, 3の順。
  static const reviewIntervalDays = [1, 3, 7];

  /// 正答率が基準以上か。四捨五入せず整数で比べる。
  static bool isPassed({required int correct, required int total}) =>
      total > 0 && correct * 100 >= total * passPercent;

  static int masteryAfter(
    int mastery, {
    required int correct,
    required int total,
  }) => isPassed(correct: correct, total: total)
      ? min(mastery + 1, maxMastery)
      : mastery;

  static bool isCompleted(int mastery) => mastery >= completedMastery;

  /// 章内の [index] 番目の節が解放済みか。[masteries] は章の節の習熟度。
  static bool isUnlocked(List<int> masteries, int index) =>
      index == 0 || isCompleted(masteries[index - 1]);

  /// 習熟度の合計 ÷（節数×最大）を四捨五入した%。
  static int chapterPercent(List<int> masteries) {
    if (masteries.isEmpty) return 0;
    final total = masteries.length * maxMastery;
    final sum = masteries.fold(0, (a, b) => a + b);
    return (sum * 200 + total) ~/ (total * 2);
  }

  static bool hasBadge(List<int> masteries) =>
      masteries.isNotEmpty && masteries.every(isCompleted);

  /// 未完了の節が残る最初の章の位置。全章が完了なら null。
  static int? recommendedChapter(List<List<int>> chapters) {
    final index = chapters.indexWhere((c) => !c.every(isCompleted));
    return index < 0 ? null : index;
  }

  static bool isReviewDue(SectionRecord? record, Day today) {
    final from = record?.reviewFrom;
    if (record == null || from == null || record.mastery < 1) return false;
    return from.daysUntil(today) >= reviewIntervalDays[record.mastery - 1];
  }

  /// 今日演習を終えたあとのストリーク。
  static StreakRecord streakAfter(StreakRecord streak, Day today) {
    final last = streak.lastDay;
    if (last == null) return StreakRecord(count: 1, lastDay: today);
    final gap = last.daysUntil(today);
    if (gap == 1) return StreakRecord(count: streak.count + 1, lastDay: today);
    // 同じ日。時計が戻った場合も、数と最後の日は変えない。
    if (gap <= 0) return streak;
    return StreakRecord(count: 1, lastDay: today);
  }

  /// 画面に出すストリーク。昨日まで続いていれば残し、2日空くと0。
  static int activeStreak(StreakRecord streak, Day today) {
    final last = streak.lastDay;
    return last != null && last.daysUntil(today) <= 1 ? streak.count : 0;
  }

  /// 1回の演習の結果を記録した新しいデータ。問題が0問なら変えない。
  static ExamProgress recordPractice(
    ExamProgress progress, {
    required String sectionId,
    required List<Answer> answers,
    required Day today,
  }) {
    if (answers.isEmpty) return progress;
    final correct = answers.where((a) => a.isCorrect).length;
    final passed = isPassed(correct: correct, total: answers.length);
    final before = progress.sections[sectionId];
    final mastery = masteryAfter(
      before?.mastery ?? 0,
      correct: correct,
      total: answers.length,
    );
    return ExamProgress(
      sections: {
        ...progress.sections,
        sectionId: SectionRecord(
          mastery: mastery,
          reviewFrom: passed ? today : before?.reviewFrom,
        ),
      },
      wrongQuestionIds: {
        for (final id in progress.wrongQuestionIds)
          if (!answers.any((a) => a.isCorrect && a.item.question.id == id)) id,
        for (final a in answers)
          if (!a.isCorrect) a.item.question.id,
      },
      streak: streakAfter(progress.streak, today),
    );
  }

  /// 間違えたままの問題と、復習時期の節の問題の和集合の件数。演習で出す単一選択だけ数える。
  static int reviewQuestionCount(
    ExamProgress progress,
    List<Question> questions,
    Day today,
  ) => questions
      .where(
        (q) =>
            q.type == QuestionType.single &&
            (progress.wrongQuestionIds.contains(q.id) ||
                isReviewDue(progress.sections[q.sectionId], today)),
      )
      .length;

  /// 試験日までの日数。試験日が今日なら0。未設定と、過ぎた試験日は null。
  static int? daysToExam(Day? examDate, Day today) {
    if (examDate == null) return null;
    final days = today.daysUntil(examDate);
    return days < 0 ? null : days;
  }

  /// ホーム用の入力。試験データに無い節の記録は無視する。
  static ProgressSnapshot snapshot(
    ExamProgress progress,
    Exam exam,
    List<Question> questions,
    Day today, {
    Day? examDate,
  }) => ProgressSnapshot(
    sections: {
      for (final chapter in exam.chapters)
        for (final section in chapter.sections)
          if (progress.sections[section.id] case final record?)
            section.id: SectionProgress(
              mastery: record.mastery,
              reviewDue: isReviewDue(record, today),
            ),
    },
    streak: activeStreak(progress.streak, today),
    daysToExam: daysToExam(examDate, today),
    reviewQuestionCount: reviewQuestionCount(progress, questions, today),
  );
}
