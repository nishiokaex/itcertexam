import '../data/exam.dart';
import '../data/localized_text.dart';
import 'node_state.dart';
import '../progress/progress_rules.dart';
import 'progress_snapshot.dart';

/// ホーム画面の表示内容。文字列は表示言語で解決済み。
class HomeModel {
  const HomeModel({
    required this.examId,
    required this.chapters,
    required this.continueEntry,
    required this.streak,
    required this.daysToExam,
  });

  final String examId;
  final List<ChapterEntry> chapters;

  /// おすすめの節が無ければ null（続きからを出さない）。
  final ContinueEntry? continueEntry;
  final int streak;
  final int? daysToExam;
}

class ChapterEntry {
  const ChapterEntry({
    required this.number,
    required this.title,
    required this.progressPercent,
    required this.remainingSections,
    required this.sections,
  });

  /// 1始まり。「第2章」「Chapter 2」の整形は画面側。
  final int number;
  final String title;
  final int progressPercent;

  /// 未完了の節の数。
  final int remainingSections;
  final List<SectionEntry> sections;

  bool get hasBadge => sections.isNotEmpty && remainingSections == 0;
}

class SectionEntry {
  const SectionEntry({
    required this.id,
    required this.label,
    required this.title,
    required this.state,
  });

  /// 節ID。演習を開くのに使う。
  final String id;

  /// 「2-1」の形の節番号。
  final String label;
  final String title;
  final NodeState state;
}

class ContinueEntry {
  const ContinueEntry({
    required this.section,
    required this.reviewQuestionCount,
  });

  final SectionEntry section;
  final int reviewQuestionCount;
}

/// ui.md 6章の進行ルール（`ProgressRules`）を節の状態に当てはめる。
/// おすすめは、未完了の節が残る最初の章の、未完了の最初の節。
HomeModel buildHomeModel(Exam exam, ProgressSnapshot progress, String lang) {
  String resolve(LocalizedText text) => text.resolve(lang, exam.languages);
  int masteryOf(Section s) => progress.sections[s.id]?.mastery ?? 0;

  final activeChapter = ProgressRules.recommendedChapter([
    for (final c in exam.chapters) [for (final s in c.sections) masteryOf(s)],
  ]);

  final chapters = [
    for (final (ci, chapter) in exam.chapters.indexed)
      _buildChapter(
        ci + 1,
        chapter,
        progress,
        resolve,
        isActive: ci == activeChapter,
      ),
  ];

  return HomeModel(
    examId: exam.id,
    chapters: chapters,
    continueEntry: activeChapter == null
        ? null
        : ContinueEntry(
            section: chapters[activeChapter].sections.firstWhere(
              (s) => s.state is Recommended,
            ),
            reviewQuestionCount: progress.reviewQuestionCount,
          ),
    streak: progress.streak,
    daysToExam: progress.daysToExam,
  );
}

ChapterEntry _buildChapter(
  int number,
  Chapter chapter,
  ProgressSnapshot progress,
  String Function(LocalizedText) resolve, {
  required bool isActive,
}) {
  final sections = <SectionEntry>[];
  final masteries = [
    for (final s in chapter.sections) progress.sections[s.id]?.mastery ?? 0,
  ];
  for (final (si, section) in chapter.sections.indexed) {
    final mastery = masteries[si];
    final reviewDue = progress.sections[section.id]?.reviewDue ?? false;
    // 取り組み中の章では、解放済みで未完了の節は先頭の1つだけなので、それがおすすめ。
    final NodeState state = switch (mastery) {
      _ when !ProgressRules.isUnlocked(masteries, si) => const Locked(),
      ProgressRules.maxMastery => Mastered(reviewDue: reviewDue),
      _ when isActive && !ProgressRules.isCompleted(mastery) =>
        const Recommended(),
      _ => Learnable(mastery: mastery, reviewDue: reviewDue),
    };
    sections.add(
      SectionEntry(
        id: section.id,
        label: '$number-${si + 1}',
        title: resolve(section.title),
        state: state,
      ),
    );
  }
  return ChapterEntry(
    number: number,
    title: resolve(chapter.title),
    progressPercent: ProgressRules.chapterPercent(masteries),
    remainingSections: masteries
        .where((m) => !ProgressRules.isCompleted(m))
        .length,
    sections: sections,
  );
}
