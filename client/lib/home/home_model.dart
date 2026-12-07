import '../data/exam.dart';
import '../data/localized_text.dart';
import 'node_state.dart';
import 'progress_snapshot.dart';

/// ホーム画面の表示内容。文字列は表示言語で解決済み。
class HomeModel {
  const HomeModel({
    required this.chapters,
    required this.continueEntry,
    required this.streak,
    required this.gems,
    required this.daysToExam,
  });

  final List<ChapterEntry> chapters;

  /// おすすめの節が無ければ null（続きからを出さない）。
  final ContinueEntry? continueEntry;
  final int streak;
  final int gems;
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

/// ui.md 6章の進行ルール。節の完了は習熟度1以上、解放は章の最初の節か前の節が完了。
/// おすすめは、未完了の節が残る最初の章の、未完了の最初の節。
HomeModel buildHomeModel(Exam exam, ProgressSnapshot progress, String lang) {
  String resolve(LocalizedText text) => text.resolve(lang, exam.languages);
  int masteryOf(Section s) => progress.sections[s.id]?.mastery ?? 0;

  final activeChapter = exam.chapters.indexWhere(
    (c) => c.sections.any((s) => masteryOf(s) == 0),
  );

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
    chapters: chapters,
    continueEntry: activeChapter < 0
        ? null
        : ContinueEntry(
            section: chapters[activeChapter].sections.firstWhere(
              (s) => s.state is Recommended,
            ),
            reviewQuestionCount: progress.reviewQuestionCount,
          ),
    streak: progress.streak,
    gems: progress.gems,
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
  var unlocked = true;
  var masterySum = 0;
  var remaining = 0;
  for (final (si, section) in chapter.sections.indexed) {
    final p = progress.sections[section.id];
    final mastery = p?.mastery ?? 0;
    final reviewDue = p?.reviewDue ?? false;
    // 取り組み中の章では、解放済みで未完了の節は先頭の1つだけなので、それがおすすめ。
    final NodeState state = switch ((unlocked, mastery)) {
      (false, _) => const Locked(),
      (_, 3) => Mastered(reviewDue: reviewDue),
      (_, 0) when isActive => const Recommended(),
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
    unlocked = mastery >= 1;
    masterySum += mastery;
    if (mastery == 0) remaining++;
  }
  return ChapterEntry(
    number: number,
    title: resolve(chapter.title),
    progressPercent: sections.isEmpty
        ? 0
        : (masterySum * 100 / (sections.length * 3)).round(),
    remainingSections: remaining,
    sections: sections,
  );
}
