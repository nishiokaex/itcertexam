// フォントを macOS から読むので、端末に依存する。
// flutter test --tags golden --run-skipped [--update-goldens] で実行する。
@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itcertexam/data/exam.dart';
import 'package:itcertexam/providers/home_provider.dart';
import 'package:material_ui/material_ui.dart';

import 'fixtures.dart';

const _cjkFont = '/Library/Fonts/Arial Unicode.ttf';

late final Exam _realExam;

/// 既定のテスト用フォントは文字とアイコンを箱で描く。日本語を含むフォントを
/// Material の既定のフォント名で読み、アイコンはアプリに同梱のものを読む。
Future<void> _loadFonts() async {
  final cjk = File(_cjkFont).readAsBytes().then(ByteData.sublistView);
  await (FontLoader('Roboto')..addFont(cjk)).load();
  final icons = rootBundle.load('fonts/MaterialIcons-Regular.otf');
  await (FontLoader('MaterialIcons')..addFont(icons)).load();
}

void main() {
  setUpAll(() async {
    _realExam = await loadRealExam();
    await _loadFonts();
    WidgetsApp.debugAllowBannerOverride = false;
  });

  for (final lang in ['ja', 'en']) {
    testWidgets('ホーム画面（$lang）', (tester) async {
      await pumpHome(
        tester,
        lang: lang,
        height: 844,
        overrides: [currentExamProvider.overrideWith((ref) async => _realExam)],
      );
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/home_$lang.png'),
      );
    });

    testWidgets('ホーム画面、3章を開く（$lang）', (tester) async {
      await pumpHome(
        tester,
        lang: lang,
        height: 1400,
        overrides: [currentExamProvider.overrideWith((ref) async => _realExam)],
      );
      await tester.tap(find.textContaining('3. '));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/home_${lang}_chapter3.png'),
      );
    });
  }
}
