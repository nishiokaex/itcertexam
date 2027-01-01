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

  /// 間違えた問題が一覧から外れる連続正解の回数。
  static const wrongClearStreak = 2;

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
      wrongStreaks: applyAnswers(progress.wrongStreaks, answers),
      bookmarkedQuestionIds: progress.bookmarkedQuestionIds,
      streak: streakAfter(progress.streak, today),
    );
  }

  /// 間違えたままの問題の更新。不正解は0にして追加し、一覧にある問題の正解は+1、
  /// [wrongClearStreak] に達したら外す。同じ問題が複数あれば解いた順に数える。
  static Map<String, int> applyAnswers(
    Map<String, int> wrongStreaks,
    List<Answer> answers,
  ) {
    final next = {...wrongStreaks};
    for (final a in answers) {
      final id = a.item.question.id;
      if (!a.isCorrect) {
        next[id] = 0;
      } else if (next[id] case final streak?) {
        if (streak + 1 >= wrongClearStreak) {
          next.remove(id);
        } else {
          next[id] = streak + 1;
        }
      }
    }
    return next;
  }

  /// 復習の演習の結果。連続正解の回数とストリークを更新し、習熟度と基準日は変えない。
  static ExamProgress recordReview(
    ExamProgress progress, {
    required List<Answer> answers,
    required Day today,
  }) => answers.isEmpty
      ? progress
      : progress.copyWith(
          wrongStreaks: applyAnswers(progress.wrongStreaks, answers),
          streak: streakAfter(progress.streak, today),
        );

  /// 復習時期の節の演習の結果。[recordReview] に加えて、正答率が基準以上の節の
  /// 基準日を今日にする。習熟度は変えない。
  static ExamProgress recordDueReview(
    ExamProgress progress, {
    required List<Answer> answers,
    required Day today,
  }) {
    final bySection = <String, List<Answer>>{};
    for (final a in answers) {
      (bySection[a.item.question.sectionId] ??= []).add(a);
    }
    return recordReview(progress, answers: answers, today: today).copyWith(
      sections: {
        ...progress.sections,
        for (final MapEntry(key: id, value: group) in bySection.entries)
          if (progress.sections[id] case final record?
              when isReviewDue(record, today) &&
                  isPassed(
                    correct: group.where((a) => a.isCorrect).length,
                    total: group.length,
                  ))
            id: SectionRecord(mastery: record.mastery, reviewFrom: today),
      },
    );
  }

  /// 間違えたままの問題。演習で出す単一選択だけ。
  static List<Question> wrongQuestions(
    ExamProgress progress,
    List<Question> questions,
  ) => [
    for (final q in questions)
      if (q.type == QuestionType.single &&
          progress.wrongStreaks.containsKey(q.id))
        q,
  ];

  /// 復習時期の節の問題。演習で出す単一選択だけ。
  static List<Question> dueQuestions(
    ExamProgress progress,
    List<Question> questions,
    Day today,
  ) => [
    for (final q in questions)
      if (q.type == QuestionType.single &&
          isReviewDue(progress.sections[q.sectionId], today))
        q,
  ];

  /// 復習時期の節の演習で、1回に出す問題。節ごとに合否を決められるよう、節の問題を
  /// まとめて選ぶ。時期を過ぎた日数の多い節から入れ、2つ目からは全問が [limit] に
  /// 収まる節だけを足す。先頭の節だけは [limit] を超えうる（`startPractice` が絞る）。
  static List<Question> dueSessionQuestions(
    ExamProgress progress,
    List<Question> questions,
    Day today, {
    int limit = practiceQuestionLimit,
  }) {
    final bySection = <String, List<Question>>{};
    for (final q in dueQuestions(progress, questions, today)) {
      (bySection[q.sectionId] ??= []).add(q);
    }
    int overdueDays(String sectionId) {
      final record = progress.sections[sectionId]!;
      return record.reviewFrom!.daysUntil(today) -
          reviewIntervalDays[record.mastery - 1];
    }

    // List.sort は同順位の並びを保証しないので、元の順番でも比べる。
    final order = bySection.keys.indexed.toList()
      ..sort((a, b) {
        final byDays = overdueDays(b.$2).compareTo(overdueDays(a.$2));
        return byDays != 0 ? byDays : a.$1.compareTo(b.$1);
      });
    final picked = <Question>[];
    for (final (_, id) in order) {
      final section = bySection[id]!;
      if (picked.isEmpty || picked.length + section.length <= limit) {
        picked.addAll(section);
      }
    }
    return picked;
  }

  /// 2区分の和集合のID。ホームの「＋復習N問」と復習タブの合計はこの件数。
  static Set<String> reviewQuestionIds(
    ExamProgress progress,
    List<Question> questions,
    Day today,
  ) => {
    for (final q in wrongQuestions(progress, questions)) q.id,
    for (final q in dueQuestions(progress, questions, today)) q.id,
  };

  static int reviewQuestionCount(
    ExamProgress progress,
    List<Question> questions,
    Day today,
  ) => reviewQuestionIds(progress, questions, today).length;

  static ExamProgress toggleBookmark(ExamProgress progress, String questionId) {
    final ids = {...progress.bookmarkedQuestionIds};
    if (!ids.remove(questionId)) ids.add(questionId);
    return progress.copyWith(bookmarkedQuestionIds: ids);
  }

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
