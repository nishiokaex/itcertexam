// ゴールデンは端末のフォントに依存するので、既定では飛ばす。
// flutter test --tags golden --run-skipped [--update-goldens] で実行する。
@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itcertexam/app.dart';
import 'package:itcertexam/progress/day.dart';
import 'package:itcertexam/progress/exam_progress.dart';
import 'package:itcertexam/settings/app_settings.dart';
import 'package:itcertexam/settings/settings_codec.dart';
import 'package:itcertexam/widgets/home/exam_switcher.dart';
import 'package:material_ui/material_ui.dart';

import '../home/fixtures.dart' show fixedNow, seededStreak;
import '../preferences.dart';
import '../progress/fixtures.dart' show encoded;
import 'fixtures.dart';

const _cjkFont = '/Library/Fonts/Arial Unicode.ttf';

/// 既定のテスト用フォントは文字とアイコンを箱で描くので、日本語を含むフォントを読む。
Future<void> _loadFonts() async {
  final cjk = File(_cjkFont).readAsBytes().then(ByteData.sublistView);
  await (FontLoader('Roboto')..addFont(cjk)).load();
  final icons = rootBundle.load('fonts/MaterialIcons-Regular.otf');
  await (FontLoader('MaterialIcons')..addFont(icons)).load();
}

Future<void> _launch(WidgetTester tester, String lang) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.localesTestValue = [Locale(lang)];
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester.pumpWidget(
    ProviderScope(
      overrides: examOverrides(ExamBundle()),
      retry: (_, _) => null,
      child: const App(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _expectGolden(String name) => expectLater(
  find.byType(MaterialApp),
  matchesGoldenFile('goldens/$name.png'),
);

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
    WidgetsApp.debugAllowBannerOverride = false;
  });

  for (final lang in ['ja', 'en']) {
    testWidgets('試験が2つのホームと、試験選択画面（$lang）', (tester) async {
      final today = Day.fromDateTime(fixedNow);
      useInMemoryPreferences(
        saved: {
          examB: encoded(
            ExamProgress(
              sections: {'c0-s0': SectionRecord(mastery: 1, reviewFrom: today)},
            ),
          ),
        },
        settings: SettingsCodec.encode(
          const AppSettings(
            selectedExamId: examB,
            examDates: {examB: Day(2026, 12, 26)},
          ),
        ),
        streak: seededStreak(today),
      );
      await _launch(tester, lang);
      await _expectGolden('home_two_exams_$lang');
      await tester.tap(find.byType(ExamSwitcher));
      await tester.pumpAndSettle();
      await _expectGolden('exam_select_$lang');
    });

    testWidgets('初回の起動の試験選択画面（$lang）', (tester) async {
      useInMemoryPreferences();
      await _launch(tester, lang);
      await _expectGolden('exam_select_first_launch_$lang');
    });
  }
}
