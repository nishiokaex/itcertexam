import '../data/exam.dart';
import 'progress_snapshot.dart';

/// #5 までの仮の学習データ。節IDをコードに書かないよう、章と節の位置で割り当てる。
/// 1章の先頭4節が習熟度3,3,2,1、2章の最初の節が習熟度1で復習時期。
ProgressSnapshot dummyProgress(Exam exam) {
  const firstChapterMastery = [3, 3, 2, 1];
  final chapters = exam.chapters;
  return ProgressSnapshot(
    sections: {
      if (chapters.isNotEmpty)
        for (final (i, section) in chapters[0].sections.take(4).indexed)
          section.id: SectionProgress(mastery: firstChapterMastery[i]),
      if (chapters.length > 1 && chapters[1].sections.isNotEmpty)
        chapters[1].sections.first.id: const SectionProgress(
          mastery: 1,
          reviewDue: true,
        ),
    },
    streak: 14,
    gems: 420,
    daysToExam: 18,
    reviewQuestionCount: 12,
  );
}
