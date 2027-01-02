import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itcertexam/app.dart';
import 'package:itcertexam/providers/home_provider.dart';
import 'package:itcertexam/providers/progress_provider.dart';

import 'home/fixtures.dart';
import 'preferences.dart';

Future<void> pumpApp(WidgetTester tester, Locale device) async {
  useInMemoryPreferences();
  tester.platformDispatcher.localesTestValue = [device];
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        noExamSelection,
        emptyContent(),
        currentExamProvider.overrideWith((ref) async => examWith([1])),
        progressSnapshotProvider.overrideWith((ref) async => progressWith({})),
      ],
      child: const App(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('端末が日本語なら日本語で起動する', (tester) async {
    await pumpApp(tester, const Locale('ja'));
    expect(find.text('ホーム'), findsOneWidget);
  });

  testWidgets('端末が英語なら英語で起動する', (tester) async {
    await pumpApp(tester, const Locale('en'));
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('プロフィールのタブで日英を切り替えられる', (tester) async {
    await pumpApp(tester, const Locale('ja'));
    await tester.tap(find.text('プロフィール'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('Profile'), findsOneWidget);
    await tester.tap(find.text('日本語'));
    await tester.pumpAndSettle();
    expect(find.text('プロフィール'), findsOneWidget);
  });
}
