// フォントを macOS から読むので、端末に依存する。
// flutter test --tags golden --run-skipped [--update-goldens] で実行する。
@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itcertexam/data/exam_content.dart';
import 'package:itcertexam/progress/day.dart';
import 'package:itcertexam/progress/exam_progress.dart';
import 'package:itcertexam/progress/progress_codec.dart';
import 'package:itcertexam/providers/content_provider.dart';
import 'package:itcertexam/providers/progress_provider.dart';
import 'package:material_ui/material_ui.dart';

import '../home/fixtures.dart';
import '../practice/fixtures.dart';
import '../preferences.dart';
import '../profile/fixtures.dart';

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

/// 実データを位置で決めた学習データで開く。間違えたままは先頭3問（連続正解0, 1, 0回）、
/// 2章の最初の節が習熟度1で復習時期、ブックマークは5〜7問目。
Future<void> _launch(
  WidgetTester tester, {
  required String lang,
  required bool empty,
}) async {
  final exam = _realContent.exam;
  final questions = _realContent.questions;
  final today = Day.fromDateTime(fixedNow);
  final yesterday = Day.fromDateTime(
    DateTime(today.year, today.month, today.day - 1),
  );
  useInMemoryPreferences(
    saved: empty
        ? {}
        : {
            exam.id: ProgressCodec.encode(
              ExamProgress(
                sections: {
                  exam.chapters[1].sections.first.id: SectionRecord(
                    mastery: 1,
                    reviewFrom: yesterday,
                  ),
                },
                wrongStreaks: {
                  questions[0].id: 0,
                  questions[1].id: 1,
                  questions[2].id: 0,
                },
                bookmarkedQuestionIds: {
                  for (final q in questions.skip(4).take(3)) q.id,
                },
                streak: StreakRecord(count: 3, lastDay: today),
              ),
            ),
          },
  );
  await launchApp(
    tester,
    deviceLanguage: lang,
    height: 844,
    overrides: [
      examContentProvider.overrideWith((ref) async => _realContent),
      clockProvider.overrideWithValue(() => fixedNow),
    ],
  );
  await openTab(tester, lang == 'ja' ? '復習' : 'Review');
}

void main() {
  setUpAll(() async {
    _realContent = await loadRealContent();
    await _loadFonts();
    WidgetsApp.debugAllowBannerOverride = false;
  });

  for (final lang in ['ja', 'en']) {
    testWidgets('復習タブ、空の状態（$lang）', (tester) async {
      await _launch(tester, lang: lang, empty: true);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/review_empty_$lang.png'),
      );
    });

    testWidgets('復習タブ、問題がある状態（$lang）', (tester) async {
      await _launch(tester, lang: lang, empty: false);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/review_populated_$lang.png'),
      );
    });
  }
}
