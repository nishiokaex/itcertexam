import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itcertexam/data/exam_content.dart';
import 'package:itcertexam/data/question.dart';
import 'package:itcertexam/progress/day.dart';
import 'package:itcertexam/providers/content_provider.dart';
import 'package:itcertexam/providers/progress_provider.dart';
import 'package:material_ui/material_ui.dart';

import '../home/fixtures.dart';
import '../practice/fixtures.dart';
import '../profile/fixtures.dart' show pumpProfile;
import '../review/fixtures.dart' show pumpReview;

/// 文字の倍率と画面幅を変えて、各画面が はみ出さない（RenderFlex overflowed を出さない）
/// ことを確かめる。幅390は基準、320は小さい端末。
const _scales = [1.0, 1.5, 2.0];
const _widths = [390.0, 320.0];

late final ExamContent _content;
late final List<Question> _questions;

Future<void> _resize(WidgetTester tester, double width) async {
  tester.view.physicalSize = Size(width, tester.view.physicalSize.height);
  await tester.pumpAndSettle();
}

/// 例外が出ておらず、文が省略されてもいない。
void _expectFits(WidgetTester tester, String reason) {
  expect(tester.takeException(), isNull, reason: reason);
  for (final paragraph in tester.renderObjectList<RenderParagraph>(
    find.byType(RichText),
  )) {
    if (paragraph.maxLines == null) {
      expect(paragraph.didExceedMaxLines, isFalse, reason: reason);
    }
  }
}

Future<void> _answerShown(WidgetTester tester, String lang) async {
  final choice = find.text(choiceText(_questions, lang, correct: false));
  await tester.ensureVisible(choice);
  await tester.pumpAndSettle();
  await tester.tap(choice);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    _content = await loadRealContent();
    _questions = realQuestionsIn(
      _content,
      _content.exam.chapters.first.sections.first.id,
    );
  });

  for (final lang in ['ja', 'en']) {
    for (final scale in _scales) {
      for (final width in _widths) {
        final name = '$lang、文字$scale倍、幅${width.toInt()}';

        testWidgets('ホーム、全章を開く（$name）', (tester) async {
          await pumpHome(
            tester,
            lang: lang,
            textScale: scale,
            height: 6000,
            saved: {
              _content.exam.id: seededProgress(
                _content.exam,
                const Day(2026, 12, 8),
              ),
            },
            streak: seededStreak(const Day(2026, 12, 8)),
            overrides: [
              examContentProvider.overrideWith((ref) async => _content),
              clockProvider.overrideWithValue(() => fixedNow),
            ],
          );
          await _resize(tester, width);
          for (final arrow
              in tester
                  .widgetList<Icon>(find.byIcon(Icons.keyboard_arrow_right))
                  .toList()) {
            await tester.tap(find.byWidget(arrow));
            await tester.pumpAndSettle();
          }
          _expectFits(tester, 'home');
        });

        testWidgets('演習、解説、結果（$name）', (tester) async {
          await pumpPractice(
            tester,
            exam: _content.exam,
            questions: _questions,
            lang: lang,
            textScale: scale,
          );
          await _resize(tester, width);
          for (var i = 0; i < _questions.length; i++) {
            _expectFits(tester, 'question $i');
            await _answerShown(tester, lang);
            _expectFits(tester, 'explanation $i');
            await tester.tap(find.byType(FilledButton));
            await tester.pumpAndSettle();
          }
          for (var n = 1; n <= _questions.length; n++) {
            final row = find.text(lang == 'ja' ? '問$n' : 'Q$n');
            await tester.scrollUntilVisible(row, 100);
            await tester.tap(row);
            await tester.pumpAndSettle();
          }
          expect(tester.takeException(), isNull, reason: 'result');
        });

        testWidgets('復習（$name）', (tester) async {
          await pumpReview(tester, lang: lang, textScale: scale, height: 3000);
          await _resize(tester, width);
          _expectFits(tester, 'review');
        });

        testWidgets('プロフィール（$name）', (tester) async {
          await pumpProfile(
            tester,
            deviceLanguage: lang,
            textScale: scale,
            height: 3000,
          );
          await _resize(tester, width);
          _expectFits(tester, 'profile');
          await tester.tap(
            find.text(lang == 'ja' ? '学習履歴の削除' : 'Delete study history'),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: 'dialog');
        });
      }
    }
  }
}
