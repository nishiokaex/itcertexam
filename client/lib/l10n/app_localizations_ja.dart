// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get appTitle => 'itcertexam';

  @override
  String get languageLabel => '言語';

  @override
  String get languageJa => '日本語';

  @override
  String get languageEn => 'English';

  @override
  String get navHome => 'ホーム';

  @override
  String get navReview => '復習';

  @override
  String get navProfile => 'プロフィール';

  @override
  String get comingSoon => '準備中';

  @override
  String daysToExam(int days) {
    return '試験まで$days日';
  }

  @override
  String get continueLabel => '続きから';

  @override
  String continueReview(int count) {
    return '＋復習$count問';
  }

  @override
  String get legendMastery => '習熟度';

  @override
  String get legendReview => '復習時期';

  @override
  String get legendLocked => '未解放';

  @override
  String chapterTitle(int number, String title) {
    return '$number. $title';
  }

  @override
  String progressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get notStarted => '未開始';

  @override
  String sectionsToBadge(int count) {
    return 'バッジまであと$count節';
  }

  @override
  String get recommended => 'おすすめ';

  @override
  String masteryLevel(int level) {
    return '習熟度 $level/3';
  }

  @override
  String get loadError => '読み込めませんでした';

  @override
  String get retry => '再試行';
}
