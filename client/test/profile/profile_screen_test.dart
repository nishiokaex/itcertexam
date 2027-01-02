import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itcertexam/app.dart';
import 'package:itcertexam/progress/day.dart';
import 'package:itcertexam/progress/exam_progress.dart';
import 'package:itcertexam/progress/progress_codec.dart';
import 'package:itcertexam/settings/app_settings.dart';
import 'package:itcertexam/settings/settings_codec.dart';
import 'package:itcertexam/settings/settings_store.dart';
import 'package:itcertexam/theme/app_colors.dart';
import 'package:itcertexam/widgets/home/continue_card.dart';
import 'package:itcertexam/widgets/home/crown_icon.dart';
import 'package:itcertexam/widgets/home/home_header.dart';
import 'package:itcertexam/widgets/practice/language_switch.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../home/fixtures.dart';
import '../practice/fixtures.dart';
import '../preferences.dart';
import 'fixtures.dart';

final _today = Day.fromDateTime(fixedNow);

Finder _inDatePicker(Finder matching) =>
    find.descendant(of: find.byType(DatePickerDialog), matching: matching);

/// 日付選択で [dayOfMonth] 日を選んで決定する（表示中の月は今日の月）。
Future<void> _pickDay(WidgetTester tester, int dayOfMonth) async {
  await tester.tap(_inDatePicker(find.text('$dayOfMonth')));
  await tester.pumpAndSettle();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

Finder _headerText(String text) =>
    find.descendant(of: find.byType(HomeHeader), matching: find.text(text));

Future<String?> _storedSettings() =>
    SharedPreferencesAsync().getString(SettingsStore.key);

void main() {
  group('試験日', () {
    testWidgets('日付選択で決めて保存し、ホームに「試験まで18日」を出す。再起動後も残る', (tester) async {
      await pumpProfile(tester);
      expect(find.text('未設定'), findsOneWidget);

      await tester.tap(find.text('設定する'));
      await tester.pumpAndSettle();
      await _pickDay(tester, 26);

      expect(find.text('2026年12月26日'), findsOneWidget);
      expect(find.text('未設定'), findsNothing);
      expect(
        SettingsCodec.decode(await _storedSettings()).examDates[examId],
        const Day(2026, 12, 26),
      );
      await openTab(tester, 'ホーム');
      expect(_headerText('試験まで18日'), findsOneWidget);

      await closeApp(tester);
      await launchApp(tester, overrides: profileOverrides());
      expect(_headerText('試験まで18日'), findsOneWidget);
    });

    testWidgets('今日より前の日は選べない', (tester) async {
      await pumpProfile(tester);
      await tester.tap(find.text('設定する'));
      await tester.pumpAndSettle();
      await _pickDay(tester, 7);

      // 7日は選べないので、最初に選ばれていた今日（8日）になる。
      expect(find.text('2026年12月8日'), findsOneWidget);
      await openTab(tester, 'ホーム');
      expect(_headerText('試験は今日'), findsOneWidget);
    });

    testWidgets('日付選択をやめると何も変わらない', (tester) async {
      await pumpProfile(tester);
      await tester.tap(find.text('設定する'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('キャンセル'));
      await tester.pumpAndSettle();
      expect(find.text('未設定'), findsOneWidget);
      expect(await _storedSettings(), isNull);
    });

    testWidgets('変更できる', (tester) async {
      await pumpProfile(
        tester,
        settings: settingsJson(examDate: const Day(2026, 12, 26)),
      );
      expect(find.text('2026年12月26日'), findsOneWidget);
      await tester.tap(find.text('変更'));
      await tester.pumpAndSettle();
      await _pickDay(tester, 20);
      expect(find.text('2026年12月20日'), findsOneWidget);
      await openTab(tester, 'ホーム');
      expect(_headerText('試験まで12日'), findsOneWidget);
    });

    testWidgets('消すとホームに日数を出さず、再起動後も消えたまま', (tester) async {
      await pumpProfile(
        tester,
        settings: settingsJson(examDate: const Day(2026, 12, 26)),
      );
      await tester.tap(find.text('試験日を消す'));
      await tester.pumpAndSettle();

      expect(find.text('未設定'), findsOneWidget);
      expect(find.text('試験日を消す'), findsNothing);
      await openTab(tester, 'ホーム');
      expect(find.textContaining('試験まで'), findsNothing);
      expect(find.textContaining('試験は今日'), findsNothing);

      await closeApp(tester);
      await launchApp(tester, overrides: profileOverrides());
      expect(find.textContaining('試験まで'), findsNothing);
    });

    testWidgets('試験日が今日なら、ホームは「試験は今日」を出す', (tester) async {
      await pumpProfile(tester, settings: settingsJson(examDate: _today));
      expect(find.text('試験日を過ぎました'), findsNothing);
      await openTab(tester, 'ホーム');
      expect(_headerText('試験は今日'), findsOneWidget);
      expect(find.textContaining('試験まで'), findsNothing);
    });

    testWidgets('試験日が明日なら「試験まで1日」', (tester) async {
      await pumpProfile(
        tester,
        settings: settingsJson(examDate: const Day(2026, 12, 9)),
      );
      await openTab(tester, 'ホーム');
      expect(_headerText('試験まで1日'), findsOneWidget);
    });

    testWidgets('試験日を過ぎたら、ホームは何も出さず、プロフィールは日付と注記を出す', (tester) async {
      await pumpProfile(
        tester,
        settings: settingsJson(examDate: const Day(2026, 12, 7)),
      );
      expect(find.text('2026年12月7日'), findsOneWidget);
      expect(find.text('試験日を過ぎました'), findsOneWidget);
      expect(find.text('変更'), findsOneWidget);

      await openTab(tester, 'ホーム');
      expect(find.textContaining('試験まで'), findsNothing);
      expect(find.textContaining('試験は今日'), findsNothing);
      expect(find.text('itcertexam'), findsOneWidget);
    });

    testWidgets('過ぎた試験日からも、今日以降の日に変更できる', (tester) async {
      await pumpProfile(
        tester,
        settings: settingsJson(examDate: const Day(2026, 12, 7)),
      );
      await tester.tap(find.text('変更'));
      await tester.pumpAndSettle();
      await _pickDay(tester, 25);
      expect(find.text('試験日を過ぎました'), findsNothing);
      await openTab(tester, 'ホーム');
      expect(_headerText('試験まで17日'), findsOneWidget);
    });

    testWidgets('月またぎ・年またぎの日数を数える', (tester) async {
      await pumpProfile(
        tester,
        settings: settingsJson(examDate: const Day(2027, 1, 2)),
        clock: () => DateTime(2026, 12, 30, 23, 59),
      );
      await openTab(tester, 'ホーム');
      expect(_headerText('試験まで3日'), findsOneWidget);
    });

    testWidgets('アプリを開いたまま日付をまたぐと、日数が今日の値になる', (tester) async {
      var now = fixedNow;
      await pumpProfile(
        tester,
        settings: settingsJson(examDate: const Day(2026, 12, 26)),
        clock: () => now,
      );
      await openTab(tester, 'ホーム');
      expect(_headerText('試験まで18日'), findsOneWidget);

      now = DateTime(2026, 12, 20, 9);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(_headerText('試験まで6日'), findsOneWidget);

      now = DateTime(2026, 12, 27, 9);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.textContaining('試験まで'), findsNothing);
      await openTab(tester, 'プロフィール');
      expect(find.text('試験日を過ぎました'), findsOneWidget);
    });

    testWidgets('英語の文言', (tester) async {
      await pumpProfile(
        tester,
        deviceLanguage: 'en',
        settings: settingsJson(examDate: const Day(2026, 12, 26)),
      );
      expect(find.text('Exam date'), findsOneWidget);
      expect(find.text('December 26, 2026'), findsOneWidget);
      expect(find.text('Clear exam date'), findsOneWidget);
      await openTab(tester, 'Home');
      expect(_headerText('18 days to exam'), findsOneWidget);

      await closeApp(tester);
      useInMemoryPreferences(
        saved: {examId: profileProgress(_today)},
        settings: settingsJson(examDate: _today),
      );
      await launchApp(
        tester,
        overrides: profileOverrides(),
        deviceLanguage: 'en',
      );
      expect(_headerText('Exam today'), findsOneWidget);

      await closeApp(tester);
      useInMemoryPreferences(
        saved: {examId: profileProgress(_today)},
        settings: settingsJson(examDate: const Day(2026, 12, 7)),
      );
      await launchApp(
        tester,
        overrides: profileOverrides(),
        deviceLanguage: 'en',
      );
      await openTab(tester, 'Profile');
      expect(find.text('Exam date has passed'), findsOneWidget);
    });
  });

  group('言語', () {
    testWidgets('端末設定・日本語・English から選べて、選んだものにチェックが付く', (tester) async {
      await pumpProfile(tester);
      for (final label in ['端末設定', '日本語', 'English']) {
        expect(find.text(label), findsOneWidget);
      }
      Finder check(String label) => find.descendant(
        of: find.ancestor(of: find.text(label), matching: find.byType(InkWell)),
        matching: find.byIcon(Icons.check),
      );
      expect(check('端末設定'), findsOneWidget);
      expect(check('日本語'), findsNothing);

      await tester.tap(find.text('日本語'));
      await tester.pumpAndSettle();
      expect(check('日本語'), findsOneWidget);
      expect(check('端末設定'), findsNothing);
    });

    testWidgets('選ぶとすぐ切り替わり、再起動後も同じ言語で起動する', (tester) async {
      await pumpProfile(tester);
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      expect(find.text('Profile'), findsOneWidget);
      expect(find.text('Settings'), findsOneWidget);

      await closeApp(tester);
      await launchApp(tester, overrides: profileOverrides());
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('ホーム'), findsNothing);
    });

    testWidgets('端末設定に戻すと端末の言語に従い、それも再起動後に残る', (tester) async {
      await pumpProfile(
        tester,
        profileTab: 'Profile',
        settings: settingsJson(language: AppLanguage.en),
      );
      expect(find.text('Device language'), findsOneWidget);

      await tester.tap(find.text('Device language'));
      await tester.pumpAndSettle();
      expect(find.text('プロフィール'), findsOneWidget);

      await closeApp(tester);
      await launchApp(tester, overrides: profileOverrides());
      expect(find.text('ホーム'), findsOneWidget);
    });

    testWidgets('端末が英語でも、保存した日本語で起動する', (tester) async {
      useInMemoryPreferences(
        saved: {examId: profileProgress(_today)},
        settings: settingsJson(language: AppLanguage.ja),
      );
      await launchApp(
        tester,
        overrides: profileOverrides(),
        deviceLanguage: 'en',
      );
      expect(find.text('ホーム'), findsOneWidget);
      expect(find.text('Home'), findsNothing);
    });

    testWidgets('設定を読み終えるまでは何も描かず、別の言語を一瞬も出さない', (tester) async {
      useInMemoryPreferences(
        saved: {examId: profileProgress(_today)},
        settings: settingsJson(language: AppLanguage.en),
      );
      tester.platformDispatcher.localesTestValue = [const Locale('ja')];
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await tester.pumpWidget(
        ProviderScope(overrides: profileOverrides(), child: const App()),
      );
      expect(find.byType(MaterialApp), findsNothing);
      expect(find.text('ホーム'), findsNothing);
      expect(find.text('Home'), findsNothing);

      await tester.pumpAndSettle();
      expect(find.text('Home'), findsOneWidget);
    });

    testWidgets('壊れた設定は端末の言語で起動する', (tester) async {
      useInMemoryPreferences(settings: '{"version": 1, broken');
      await launchApp(
        tester,
        overrides: profileOverrides(),
        deviceLanguage: 'en',
      );
      expect(find.text('Home'), findsOneWidget);
    });

    testWidgets('演習画面の日英切り替えも保存される', (tester) async {
      useInMemoryPreferences();
      await launchApp(
        tester,
        overrides: practiceOverrides(examWith([1]), questionsFor('c0-s0', 3)),
      );
      await tester.tap(find.byType(ContinueCard));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(LanguageSwitch));
      await tester.pumpAndSettle();
      expect(find.textContaining('Question'), findsOneWidget);

      await closeApp(tester);
      await launchApp(tester, overrides: profileOverrides());
      expect(find.text('Home'), findsOneWidget);
    });
  });

  group('学習履歴の削除', () {
    Future<void> openDialog(WidgetTester tester) async {
      await tester.tap(find.text('学習履歴の削除'));
      await tester.pumpAndSettle();
    }

    testWidgets('キャンセルなら何も消えない', (tester) async {
      await pumpProfile(tester);
      await openDialog(tester);
      expect(find.text('学習履歴を削除しますか？'), findsOneWidget);

      await tester.tap(find.text('キャンセル'));
      await tester.pumpAndSettle();
      expect(find.text('学習履歴を削除しますか？'), findsNothing);
      expect(find.text('学習履歴を削除しました'), findsNothing);

      await openTab(tester, 'ホーム');
      expect(_headerText('3'), findsOneWidget);
      expect(find.text('67%'), findsOneWidget);
    });

    testWidgets('確認の文言に試験名、解答の記録、ブックマークが含まれる（日英）', (tester) async {
      await pumpProfile(tester);
      await openDialog(tester);
      expect(find.textContaining('「試験」の習熟度'), findsOneWidget);
      expect(find.textContaining('解答の記録、ブックマーク'), findsOneWidget);
      expect(find.textContaining('ストリークと、試験日・言語の設定は残ります'), findsOneWidget);

      await pumpProfile(tester, deviceLanguage: 'en');
      await tester.tap(find.text('Delete study history'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('answer history and bookmarks'),
        findsOneWidget,
      );
    });

    testWidgets('確認する前には削除しない（ダイアログを出している間は残っている）', (tester) async {
      await pumpProfile(tester);
      await openDialog(tester);
      final raw = await SharedPreferencesAsync().getString(
        'itcertexam.progress.$examId',
      );
      expect(raw, isNotNull);
    });

    testWidgets('削除すると、習熟度が初期状態に戻り、ストリーク、試験日、言語は残る', (tester) async {
      await pumpProfile(
        tester,
        settings: settingsJson(
          language: AppLanguage.ja,
          examDate: const Day(2026, 12, 26),
        ),
      );
      await openDialog(tester);
      await tester.tap(find.text('削除する'));
      await tester.pumpAndSettle();
      expect(find.text('学習履歴を削除しました'), findsOneWidget);

      // 設定は残っている。
      expect(find.text('2026年12月26日'), findsOneWidget);
      expect(find.text('未獲得'), findsNWidgets(3));
      expect(find.text('獲得済み'), findsNothing);

      await openTab(tester, 'ホーム');
      expect(_headerText('3'), findsOneWidget);
      expect(_headerText('試験まで18日'), findsOneWidget);
      expect(find.text('67%'), findsNothing);
      expect(find.text('未開始'), findsNWidgets(3));
      expect(find.text('1-1 節0-0'), findsOneWidget);

      // 再起動しても初期状態のまま、設定は残る。
      await closeApp(tester);
      await launchApp(tester, overrides: profileOverrides());
      expect(_headerText('3'), findsOneWidget);
      expect(_headerText('試験まで18日'), findsOneWidget);
      expect(find.text('未開始'), findsNWidgets(3));
    });
  });

  group('章バッジ', () {
    Finder row(String title) => find.ancestor(
      of: find.text(title),
      matching: find.byType(MergeSemantics),
    );

    Color crownColor(WidgetTester tester, String title) => tester
        .widget<CrownIcon>(
          find.descendant(of: row(title), matching: find.byType(CrownIcon)),
        )
        .color;

    testWidgets('保存した学習データから、獲得済みと未獲得を章ごとに出す', (tester) async {
      await pumpProfile(tester);
      expect(find.text('章バッジ'), findsOneWidget);
      for (final (title, earned) in [
        ('1. 章0', true),
        ('2. 章1', false),
        ('3. 章2', false),
      ]) {
        expect(
          find.descendant(
            of: row(title),
            matching: find.text(earned ? '獲得済み' : '未獲得'),
          ),
          findsOneWidget,
          reason: title,
        );
      }
      expect(find.text('獲得済み'), findsOneWidget);
    });

    testWidgets('獲得済みは緑で、未獲得は緑を使わず灰色', (tester) async {
      await pumpProfile(tester);
      expect(crownColor(tester, '1. 章0'), AppColors.done);
      expect(crownColor(tester, '2. 章1'), isNot(AppColors.done));
      expect(crownColor(tester, '3. 章2'), isNot(AppColors.done));
      expect(
        find.descendant(
          of: row('1. 章0'),
          matching: find.byIcon(Icons.check_circle),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: row('2. 章1'),
          matching: find.byIcon(Icons.check_circle),
        ),
        findsNothing,
      );
    });

    testWidgets('全章の全節を完了すると、全部が獲得済み', (tester) async {
      await pumpProfile(
        tester,
        saved: {
          examId: ProgressCodec.encode(
            ExamProgress(
              sections: {
                for (final chapter in profileContent.exam.chapters)
                  for (final section in chapter.sections)
                    section.id: const SectionRecord(mastery: 1),
              },
            ),
          ),
        },
      );
      expect(find.text('獲得済み'), findsNWidgets(3));
      expect(find.text('未獲得'), findsNothing);
    });

    testWidgets('学習データが無ければ、すべて未獲得', (tester) async {
      await pumpProfile(tester, saved: {});
      expect(find.text('未獲得'), findsNWidgets(3));
      expect(find.text('獲得済み'), findsNothing);
    });

    testWidgets('英語の章名と文言', (tester) async {
      await pumpProfile(tester, deviceLanguage: 'en');
      expect(find.text('Chapter badges'), findsOneWidget);
      expect(find.text('1. Chapter title 0'), findsOneWidget);
      expect(find.text('Earned'), findsOneWidget);
      expect(find.text('Not earned'), findsNWidgets(2));
    });
  });

  group('画面の中身', () {
    testWidgets('上から 試験日 / 章バッジ / 設定（言語、学習履歴の削除）の順に並ぶ', (tester) async {
      await pumpProfile(tester);
      double top(String text) => tester.getTopLeft(find.text(text)).dy;
      final order = [
        top('試験日'),
        top('章バッジ'),
        top('設定'),
        top('言語'),
        top('学習履歴の削除'),
      ];
      expect(order, [...order]..sort());
      expect(order.toSet(), hasLength(order.length));
    });

    testWidgets('テーマ、ジェム、課金、ログインの入口は無い', (tester) async {
      await pumpProfile(tester);
      for (final text in [
        'テーマ',
        'ダーク',
        'ライト',
        'ジェム',
        '課金',
        '購入',
        'ログイン',
        'サインイン',
        'アカウント',
      ]) {
        expect(find.textContaining(text), findsNothing, reason: text);
      }
      expect(find.byIcon(Icons.diamond), findsNothing);
      expect(find.byType(Switch), findsNothing);
      expect(find.byType(SegmentedButton<Object?>), findsNothing);
    });

    testWidgets('テーマの項目は英語でも無い', (tester) async {
      await pumpProfile(tester, deviceLanguage: 'en');
      for (final text in [
        'Theme',
        'Dark',
        'Light',
        'Gems',
        'Purchase',
        'Sign',
      ]) {
        expect(find.textContaining(text), findsNothing, reason: text);
      }
    });

    testWidgets('タップ領域は44×44以上', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpProfile(
        tester,
        settings: settingsJson(examDate: const Day(2026, 12, 26)),
      );
      Finder tappable(String text) => find
          .ancestor(of: find.text(text), matching: find.byType(InkWell))
          .first;
      final targets = {
        'exam date row': tappable('変更'),
        'clear exam date': find.widgetWithText(TextButton, '試験日を消す'),
        'language system': tappable('端末設定'),
        'language ja': tappable('日本語'),
        'language en': tappable('English'),
        'delete history': tappable('学習履歴の削除'),
        for (final label in ['ホーム', '復習', 'プロフィール'])
          'nav $label': find.widgetWithText(NavigationDestination, label),
      };
      for (final MapEntry(:key, :value) in targets.entries) {
        final size = tester.getSize(value);
        expect(size.width, greaterThanOrEqualTo(44), reason: key);
        expect(size.height, greaterThanOrEqualTo(44), reason: key);
      }
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

      await tester.tap(find.text('学習履歴の削除'));
      await tester.pumpAndSettle();
      for (final label in ['キャンセル', '削除する']) {
        final size = tester.getSize(find.widgetWithText(TextButton, label));
        expect(size.width, greaterThanOrEqualTo(44), reason: label);
        expect(size.height, greaterThanOrEqualTo(44), reason: label);
      }
      semantics.dispose();
    });

    for (final lang in ['ja', 'en']) {
      for (final scale in [1.0, 1.3]) {
        testWidgets('幅390ではみ出さず省略もしない（$lang、文字$scale倍）', (tester) async {
          await pumpProfile(
            tester,
            deviceLanguage: lang,
            textScale: scale,
            height: 2000,
            settings: settingsJson(examDate: const Day(2026, 12, 7)),
          );
          expect(tester.takeException(), isNull);
          for (final paragraph in tester.renderObjectList<RenderParagraph>(
            find.byType(RichText),
          )) {
            expect(
              paragraph.didExceedMaxLines,
              isFalse,
              reason: paragraph.text.toPlainText(),
            );
          }
        });
      }
    }
  });
}
