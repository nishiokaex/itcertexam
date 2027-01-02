import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/question.dart';
import '../progress/day.dart';
import '../progress/progress_rules.dart';
import 'content_provider.dart';
import 'progress_provider.dart';

/// ブックマーク一覧の1行。本文は表示言語。
class BookmarkEntry {
  const BookmarkEntry({
    required this.questionId,
    required this.text,
    required this.sectionTitle,
  });

  final String questionId;
  final String text;
  final String sectionTitle;
}

/// 復習タブの入力。
class ReviewModel {
  const ReviewModel({
    required this.examId,
    required this.wrongCount,
    required this.dueCount,
    required this.totalCount,
    required this.bookmarks,
  });

  final String examId;

  /// 区分ごとの件数は重ねて数える。
  final int wrongCount;
  final int dueCount;

  /// 重複なし。ホームの「＋復習N問」と同じ。
  final int totalCount;
  final List<BookmarkEntry> bookmarks;
}

/// 引数は表示言語の言語コード。試験データに無いブックマークのIDは含めない。
final reviewModelProvider = FutureProvider.family<ReviewModel, String>((
  ref,
  lang,
) async {
  final content = await ref.watch(examContentProvider.future);
  final progress = await ref.watch(progressProvider(content.exam.id).future);
  final today = Day.fromDateTime(ref.watch(clockProvider)());
  final languages = content.exam.languages;
  final sectionTitles = {
    for (final chapter in content.exam.chapters)
      for (final section in chapter.sections)
        section.id: section.title.resolve(lang, languages),
  };
  final questions = content.questions;
  return ReviewModel(
    examId: content.exam.id,
    wrongCount: ProgressRules.wrongQuestions(progress, questions).length,
    dueCount: ProgressRules.dueQuestions(progress, questions, today).length,
    totalCount: ProgressRules.reviewQuestionCount(progress, questions, today),
    bookmarks: [
      for (final q in questions)
        if (q.type == QuestionType.single &&
            progress.bookmarkedQuestionIds.contains(q.id))
          BookmarkEntry(
            questionId: q.id,
            text: q.question.resolve(lang, languages),
            sectionTitle: sectionTitles[q.sectionId] ?? '',
          ),
    ],
  );
});
