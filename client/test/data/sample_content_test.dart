import 'package:flutter_test/flutter_test.dart';
import 'package:itcertexam/data/content_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('試験一覧に CLF-C02 がある', () async {
    expect(await ContentRepository().loadExamIds(), contains('aws-clf-c02'));
  });

  test('CLF-C02 は4章・19節・12問で、各章3問', () async {
    final content = await ContentRepository().loadExam('aws-clf-c02');
    final chapters = content.exam.chapters;
    expect(chapters.map((c) => c.id), [
      'cloud-concepts',
      'security',
      'technology',
      'billing',
    ]);
    expect(chapters.map((c) => c.sections.length), [4, 4, 8, 3]);
    expect(content.questions, hasLength(12));

    for (final chapter in chapters) {
      final sectionIds = {for (final s in chapter.sections) s.id};
      final count = content.questions
          .where((q) => sectionIds.contains(q.sectionId))
          .length;
      expect(count, 3, reason: chapter.id);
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
}
