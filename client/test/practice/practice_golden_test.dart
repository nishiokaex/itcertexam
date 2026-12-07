// フォントを macOS から読むので、端末に依存する。
// flutter test --tags golden --run-skipped [--update-goldens] で実行する。
@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itcertexam/data/exam_content.dart';
import 'package:itcertexam/data/question.dart';
import 'package:itcertexam/widgets/home/continue_card.dart';
import 'package:material_ui/material_ui.dart';

import '../home/fixtures.dart';
import 'fixtures.dart';

const _cjkFont = '/Library/Fonts/Arial Unicode.ttf';

late final ExamContent _content;
late final List<Question> _questions;

/// home_golden_test.dart と同じ。日本語を含むフォントとアイコンを読む。
Future<void> _loadFonts() async {
  final cjk = File(_cjkFont).readAsBytes().then(ByteData.sublistView);
  await (FontLoader('Roboto')..addFont(cjk)).load();
  final icons = rootBundle.load('fonts/MaterialIcons-Regular.otf');
  await (FontLoader('MaterialIcons')..addFont(icons)).load();
}

void main() {
  setUpAll(() async {
    _content = await loadRealContent();
    // 実データの5問を、最初の節（おすすめ）の問題にする。
    _questions = realQuestionsIn(
      _content,
      _content.exam.chapters.first.sections.first.id,
    );
    await _loadFonts();
    WidgetsApp.debugAllowBannerOverride = false;
  });

  for (final lang in ['ja', 'en']) {
    Future<void> start(WidgetTester tester) async {
      await pumpHome(
        tester,
        lang: lang,
        height: 844,
        overrides: practiceOverrides(_content.exam, _questions),
      );
      await tester.tap(find.byType(ContinueCard));
      await tester.pumpAndSettle();
    }

    Future<void> answer(WidgetTester tester, {required bool correct}) async {
      await tester.tap(
        find.text(choiceText(_questions, lang, correct: correct)),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('演習（$lang）', (tester) async {
      await start(tester);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/practice_$lang.png'),
      );
    });

    testWidgets('解説、不正解（$lang）', (tester) async {
      await start(tester);
      await answer(tester, correct: false);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/practice_${lang}_explaining.png'),
      );
    });

    testWidgets('結果、1問目の見直しを開く（$lang）', (tester) async {
      await start(tester);
      for (var i = 0; i < _questions.length; i++) {
        await answer(tester, correct: i != 0 && i != 3);
        await tester.tap(find.byType(FilledButton));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text(lang == 'ja' ? '問1' : 'Q1'));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/practice_${lang}_result.png'),
      );
    });
  }
}
