import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itcertexam/app.dart';
import 'package:itcertexam/data/exam_content.dart';
import 'package:itcertexam/progress/day.dart';
import 'package:itcertexam/progress/exam_progress.dart';
import 'package:itcertexam/progress/progress_codec.dart';
import 'package:itcertexam/providers/content_provider.dart';
import 'package:itcertexam/providers/progress_provider.dart';
import 'package:itcertexam/settings/app_settings.dart';
import 'package:itcertexam/settings/settings_codec.dart';

import '../home/fixtures.dart';
import '../practice/fixtures.dart';
import '../preferences.dart';

/// 3章（各2節）の試験。節IDは「c章-s節」。2章の最初の節に問題が3問。
final profileContent = ExamContent(
  exam: examWith([2, 2, 2]),
  questions: questionsFor('c1-s0', 3),
);

/// 試験IDは [examWith] の既定の `test`。
const examId = 'test';

/// 1章はバッジ獲得、2章は取り組み中。基準日は [today]。
String profileProgress(Day today) => ProgressCodec.encode(
  ExamProgress(
    sections: {
      'c0-s0': SectionRecord(mastery: 3, reviewFrom: today),
      'c0-s1': SectionRecord(mastery: 1, reviewFrom: today),
      'c1-s0': SectionRecord(mastery: 1, reviewFrom: today),
    },
  ),
);

String settingsJson({
  AppLanguage language = AppLanguage.system,
  Day? examDate,
}) => SettingsCodec.encode(
  AppSettings(language: language, examDates: {examId: ?examDate}),
);

List<Override> profileOverrides({DateTime Function()? clock}) => [
  examContentProvider.overrideWith((ref) async => profileContent),
  clockProvider.overrideWithValue(clock ?? () => fixedNow),
];

/// 幅390でアプリを起動する。保存先には触らないので、続けて呼ぶと再起動になる。
/// 先に [useInMemoryPreferences] で保存先を決める。
Future<void> launchApp(
  WidgetTester tester, {
  required List<Override> overrides,
  String deviceLanguage = 'ja',
  double textScale = 1,
  double height = 1000,
}) async {
  tester.view.physicalSize = Size(390, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.localesTestValue = [Locale(deviceLanguage)];
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [noExamSelection, ...overrides],
      retry: (_, _) => null,
      child: const App(),
    ),
  );
  await tester.pumpAndSettle();
}

/// アプリを終了する。次の [launchApp] が再起動になる。
Future<void> closeApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
}

/// 保存データを入れて起動し、プロフィールのタブを開く。
Future<void> pumpProfile(
  WidgetTester tester, {
  String deviceLanguage = 'ja',

  /// 開くタブの名前。保存した言語が端末の言語と違うときに指定する。
  String? profileTab,
  Map<String, String>? saved,
  String? settings,
  DateTime Function()? clock,
  double textScale = 1,
  double height = 1000,
}) async {
  useInMemoryPreferences(
    saved: saved ?? {examId: profileProgress(Day.fromDateTime(fixedNow))},
    settings: settings,
    streak: seededStreak(Day.fromDateTime(fixedNow)),
  );
  await launchApp(
    tester,
    overrides: profileOverrides(clock: clock),
    deviceLanguage: deviceLanguage,
    textScale: textScale,
    height: height,
  );
  await openTab(
    tester,
    profileTab ?? (deviceLanguage == 'ja' ? 'プロフィール' : 'Profile'),
  );
}

Future<void> openTab(WidgetTester tester, String label) async {
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}
