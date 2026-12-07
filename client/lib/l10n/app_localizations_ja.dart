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
  String get homeTitle => 'IT資格試験対策';

  @override
  String get homeMessage => '4択問題と解説で学習します。';

  @override
  String get languageLabel => '言語';

  @override
  String get languageJa => '日本語';

  @override
  String get languageEn => 'English';
}
