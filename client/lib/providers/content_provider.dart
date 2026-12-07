import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/content_repository.dart';
import '../data/exam_content.dart';

final contentRepositoryProvider = Provider<ContentRepository>(
  (ref) => ContentRepository(),
);

/// exams.json の先頭の試験の章・節と問題。選択UIは別Issue。
final examContentProvider = FutureProvider<ExamContent>((ref) async {
  final repository = ref.watch(contentRepositoryProvider);
  final examIds = await repository.loadExamIds();
  return repository.loadExam(examIds.first);
});
