import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itcertexam/data/exam_content.dart';
import 'package:itcertexam/practice/practice_session.dart';
import 'package:itcertexam/providers/content_provider.dart';
import 'package:itcertexam/providers/home_provider.dart';
import 'package:itcertexam/providers/practice_provider.dart';
import 'package:itcertexam/providers/progress_provider.dart';

import '../home/fixtures.dart';
import '../preferences.dart';
import 'fixtures.dart';

final _exam = examWith([2]);

ProviderContainer _container() {
  final container = ProviderContainer(
    overrides: [
      examContentProvider.overrideWith(
        (ref) async =>
            ExamContent(exam: _exam, questions: questionsFor('c0-s0', 2)),
      ),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  const request = (sectionId: 'c0-s0', seed: 1);

  setUp(useInMemoryPreferences);

  test('currentExamProvider は examContentProvider の試験', () async {
    final container = _container();
    expect(await container.read(currentExamProvider.future), same(_exam));
  });

  test('問題0問の節は null', () async {
    final container = _container();
    final empty = (sectionId: 'c0-s1', seed: 1);
    container.listen(practiceProvider(empty), (_, _) {});
    expect(await container.read(practiceProvider(empty).future), isNull);
  });

  test('状態に合わない操作は無視する（連打で2回進まない）', () async {
    final container = _container();
    final provider = practiceProvider(request);
    container.listen(provider, (_, _) {});
    final notifier = container.read(provider.notifier);
    PracticeState? read() => container.read(provider).value;

    final start = await container.read(provider.future) as Asking;
    notifier.next();
    expect(read(), same(start), reason: '出題中の next は無視');

    final first = start.current.choiceOrder.first;
    notifier
      ..select(first)
      ..select(start.current.choiceOrder.last);
    final explaining = read() as Explaining;
    expect(
      explaining.current.selectedChoiceId,
      first,
      reason: '解説中の select は無視',
    );

    notifier
      ..next()
      ..next();
    expect(read(), isA<Asking>(), reason: '2回目の next は出題中なので無視');
    expect((read() as Asking).done, hasLength(1));

    final second = (read() as Asking).current;
    notifier
      ..select(second.choiceOrder.first)
      ..next();
    final finished = read();
    expect(finished, isA<Finished>());
    notifier
      ..select(second.choiceOrder.first)
      ..next();
    expect(read(), same(finished), reason: '結果での操作は無視');

    await Future<void>.delayed(Duration.zero);
    final progress = await container.read(progressProvider.future);
    expect(progress.sections.keys, ['c0-s0'], reason: '結果に着いたとき1回だけ記録');
  });
}
