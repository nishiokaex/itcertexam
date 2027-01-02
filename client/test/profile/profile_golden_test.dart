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
import 'package:itcertexam/settings/app_settings.dart';
import 'package:itcertexam/settings/settings_codec.dart';
import 'package:material_ui/material_ui.dart';

import '../home/fixtures.dart';
import '../practice/fixtures.dart';
import '../preferences.dart';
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
/// ストリーク3。試験日は2026-12-26（今日の2026-12-08から18日後）。
Future<void> _launch(
  WidgetTester tester, {
  required String lang,
  required double height,
  Day? examDate = const Day(2026, 12, 26),
}) async {
  useInMemoryPreferences(
    saved: {
      _realContent.exam.id: seededProgress(
        _realContent.exam,
        Day.fromDateTime(fixedNow),
      ),
    },
    settings: SettingsCodec.encode(
      AppSettings(examDates: {_realContent.exam.id: ?examDate}),
    ),
    streak: seededStreak(Day.fromDateTime(fixedNow)),
  );
  await launchApp(
    tester,
    deviceLanguage: lang,
    height: height,
    overrides: [
      examContentProvider.overrideWith((ref) async => _realContent),
      clockProvider.overrideWithValue(() => fixedNow),
    ],
  );
}

void main() {
  setUpAll(() async {
    _realContent = await loadRealContent();
    await _loadFonts();
    WidgetsApp.debugAllowBannerOverride = false;
  });

  for (final lang in ['ja', 'en']) {
    final profileTab = lang == 'ja' ? 'プロフィール' : 'Profile';

    testWidgets('プロフィール、試験日あり（$lang）', (tester) async {
      await _launch(tester, lang: lang, height: 844);
      await openTab(tester, profileTab);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/profile_$lang.png'),
      );
    });

    testWidgets('プロフィール、試験日なし（$lang）', (tester) async {
      await _launch(tester, lang: lang, height: 844, examDate: null);
      await openTab(tester, profileTab);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/profile_no_exam_date_$lang.png'),
      );
    });

    testWidgets('学習履歴の削除の確認（$lang）', (tester) async {
      await _launch(tester, lang: lang, height: 844);
      await openTab(tester, profileTab);
      await tester.tap(
        find.text(lang == 'ja' ? '学習履歴の削除' : 'Delete study history'),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/profile_delete_dialog_$lang.png'),
      );
    });

    testWidgets('ホーム、試験日あり（$lang）', (tester) async {
      await _launch(tester, lang: lang, height: 844);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/home_exam_date_$lang.png'),
      );
    });
  }
}
