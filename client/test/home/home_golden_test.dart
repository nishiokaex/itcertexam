// フォントを macOS から読むので、端末に依存する。
// flutter test --tags golden --run-skipped [--update-goldens] で実行する。
@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itcertexam/data/exam_content.dart';
import 'package:itcertexam/progress/day.dart';
import 'package:itcertexam/providers/content_provider.dart';
import 'package:itcertexam/providers/progress_provider.dart';
import 'package:material_ui/material_ui.dart';

import '../practice/fixtures.dart';
import 'fixtures.dart';

const _cjkFont = '/Library/Fonts/Arial Unicode.ttf';

late final ExamContent _realContent;

/// 既定のテスト用フォントは文字とアイコンを箱で描く。日本語を含むフォントを
/// Material の既定のフォント名で読み、アイコンはアプリに同梱のものを読む。
Future<void> _loadFonts() async {
  final cjk = File(_cjkFont).readAsBytes().then(ByteData.sublistView);
  await (FontLoader('Roboto')..addFont(cjk)).load();
  final icons = rootBundle.load('fonts/MaterialIcons-Regular.otf');
  await (FontLoader('MaterialIcons')..addFont(icons)).load();
}

/// 実データを保存データから読む。1章はバッジ獲得、2章の最初の節は習熟度1で復習時期、
/// ストリーク3。現在時刻は固定。
final _overrides = [
  examContentProvider.overrideWith((ref) async => _realContent),
  clockProvider.overrideWithValue(() => fixedNow),
];

Map<String, String> get _saved => {
  _realContent.exam.id: seededProgress(
    _realContent.exam,
    Day.fromDateTime(fixedNow),
  ),
};

void main() {
  setUpAll(() async {
    _realContent = await loadRealContent();
    await _loadFonts();
    WidgetsApp.debugAllowBannerOverride = false;
  });

  for (final lang in ['ja', 'en']) {
    testWidgets('ホーム画面（$lang）', (tester) async {
      await pumpHome(
        tester,
        lang: lang,
        height: 844,
        saved: _saved,
        streak: seededStreak(Day.fromDateTime(fixedNow)),
        overrides: _overrides,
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
        saved: _saved,
        streak: seededStreak(Day.fromDateTime(fixedNow)),
        overrides: _overrides,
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
