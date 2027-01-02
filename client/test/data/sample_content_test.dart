import 'package:flutter_test/flutter_test.dart';
import 'package:itcertexam/data/content_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('試験一覧は CLF-C02、SAA-C03 の順', () async {
    expect(await ContentRepository().loadExamIds(), [
      'aws-clf-c02',
      'aws-saa-c03',
    ]);
  });

  test('CLF-C02 は4章・19節で、章ごとの問題数が決まっている', () async {
    final content = await ContentRepository().loadExam('aws-clf-c02');
    final chapters = content.exam.chapters;
    expect(chapters.map((c) => c.id), [
      'cloud-concepts',
      'security',
      'technology',
      'billing',
    ]);
    expect(chapters.map((c) => c.sections.length), [4, 4, 8, 3]);

    // 問題を書き足した章から、目標の問題数に更新する（未着手の章はサンプルの3問）。
    final expectedCounts = [29, 39, 42, 16];
    for (final (i, chapter) in chapters.indexed) {
      final sectionIds = {for (final s in chapter.sections) s.id};
      final count = content.questions
          .where((q) => sectionIds.contains(q.sectionId))
          .length;
      expect(count, expectedCounts[i], reason: chapter.id);
    }
  });

  test('第2章の節は ui.md 5章の順番どおり', () async {
    final content = await ContentRepository().loadExam('aws-clf-c02');
    final security = content.exam.chapters[1];
    expect(security.sections.map((s) => s.title.resolve('ja', [])), [
      'IAM',
      '責任共有モデル',
      'セキュリティサービス',
      'コンプライアンス',
    ]);
  });

  test('SAA-C03 は4章・14節で、節ごとの問題数が設計書の表と一致する', () async {
    final content = await ContentRepository().loadExam('aws-saa-c03');
    int countOf(String sectionId) =>
        content.questions.where((q) => q.sectionId == sectionId).length;

    expect(
      {
        for (final chapter in content.exam.chapters)
          chapter.id: {for (final s in chapter.sections) s.id: countOf(s.id)},
      },
      {
        'secure-architectures': {
          'access-control': 13,
          'workload-security': 13,
          'data-security': 13,
        },
        'resilient-architectures': {
          'loose-coupling': 17,
          'high-availability': 17,
        },
        'high-performing-architectures': {
          'storage-performance': 6,
          'compute-performance': 7,
          'database-performance': 6,
          'network-performance': 6,
          'data-ingestion': 6,
        },
        'cost-optimized-architectures': {
          'storage-cost': 7,
          'compute-cost': 7,
          'database-cost': 6,
          'network-cost': 6,
        },
      },
    );
  });
}
