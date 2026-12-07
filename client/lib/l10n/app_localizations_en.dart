// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'itcertexam';

  @override
  String get homeTitle => 'IT Certification Exam Prep';

  @override
  String get homeMessage =>
      'Study with four-choice questions and explanations.';

  @override
  String get languageLabel => 'Language';

  @override
  String get languageJa => '日本語';

  @override
  String get languageEn => 'English';
}
