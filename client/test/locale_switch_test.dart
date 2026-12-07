import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itcertexam/app.dart';
import 'package:material_ui/material_ui.dart';

Future<void> pumpApp(WidgetTester tester, Locale device) async {
  tester.platformDispatcher.localesTestValue = [device];
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  await tester.pumpWidget(const ProviderScope(child: App()));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('端末が日本語なら日本語で起動する', (tester) async {
    await pumpApp(tester, const Locale('ja'));
    expect(find.text('IT資格試験対策'), findsOneWidget);
  });

  testWidgets('端末が英語なら英語で起動する', (tester) async {
    await pumpApp(tester, const Locale('en'));
    expect(find.text('IT Certification Exam Prep'), findsOneWidget);
  });

  testWidgets('アプリ内で日英を切り替えられる', (tester) async {
    await pumpApp(tester, const Locale('ja'));
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('IT Certification Exam Prep'), findsOneWidget);
    await tester.tap(find.text('日本語'));
    await tester.pumpAndSettle();
    expect(find.text('IT資格試験対策'), findsOneWidget);
  });
}
